----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 10:05:58 PM
-- Design Name: 
-- Module Name: top - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top is
    generic (
        -- Gia tri cho clock FPGA 100 MHz
        FRAME_CYCLES      : positive := 10_000_000;
        RTC_POLL_CYCLES   : positive := 100_000_000;
        I2C_QUARTER_CYCLES : positive := 250;
        DEBOUNCE_CYCLES : positive := 500_000
    );

    port (
        clk       : in std_logic;
        btn_reset : in std_logic;
        sw0       : in std_logic;
        btn_hour  : in std_logic := '0';
        btn_minute : in std_logic := '0';
        btn_second : in std_logic := '0';

        -- Ket noi MAX7219
        max_din   : out std_logic;
        max_sclk  : out std_logic;
        max_cs    : out std_logic;

        -- Ket noi DS3231
        rtc_scl   : inout std_logic;
        rtc_sda   : inout std_logic;

        -- LED trang thai
        led       : out std_logic_vector(3 downto 0)
    );
end top;

architecture Behavioral of top is

    -- Reset: kich hoat ngay, nha reset theo clock
    signal reset_sync : std_logic_vector(1 downto 0)
                        := (others => '1');
    signal rst : std_logic;

    -- Dong bo cong tac SW0 vao mien clock
    signal sw_sync : std_logic_vector(1 downto 0)
                     := (others => '0');

    attribute ASYNC_REG : string;
    attribute ASYNC_REG of reset_sync : signal is "TRUE";
    attribute ASYNC_REG of sw_sync    : signal is "TRUE";

    signal hours_bcd   : std_logic_vector(7 downto 0);
    signal minutes_bcd : std_logic_vector(7 downto 0);
    signal seconds_bcd : std_logic_vector(7 downto 0);

    signal rtc_start : std_logic := '0';
    signal rtc_write : std_logic := '0';
    signal set_hours, set_minutes, set_seconds : std_logic_vector(7 downto 0)
                                                := (others => '0');
    signal btn_meta, btn_sync, btn_stable, btn_pulse : std_logic_vector(2 downto 0)
                                                     := (others => '0');
    type debounce_array is array (0 to 2) of integer range 0 to DEBOUNCE_CYCLES - 1;
    signal debounce_count : debounce_array := (others => 0);
    signal adjust_pending : integer range 0 to 3 := 0;
    attribute ASYNC_REG of btn_meta : signal is "TRUE";
    attribute ASYNC_REG of btn_sync : signal is "TRUE";

    function increment_bcd(value : std_logic_vector(7 downto 0);
                           maximum : natural) return std_logic_vector is
        variable number : natural;
    begin
        number := to_integer(unsigned(value(7 downto 4))) * 10
                  + to_integer(unsigned(value(3 downto 0)));
        if number >= maximum then
            number := 0;
        else
            number := number + 1;
        end if;
        return std_logic_vector(to_unsigned(number / 10, 4)) &
               std_logic_vector(to_unsigned(number mod 10, 4));
    end function;

    signal rtc_busy  : std_logic;
    signal rtc_valid : std_logic;
    signal rtc_error : std_logic;

    signal time_received : std_logic := '0';

    type poll_state_type is (
        REQUEST_READ,
        WAIT_BUSY,
        WAIT_RESULT,
        POLL_WAIT
    );

    signal poll_state : poll_state_type := REQUEST_READ;

    signal poll_counter : integer
                          range 0 to RTC_POLL_CYCLES - 1 := 0;

begin

    -- btn_reset = 1: reset
    process(clk, btn_reset)
    begin
        if btn_reset = '1' then
            reset_sync <= (others => '1');
        elsif rising_edge(clk) then
            reset_sync <= reset_sync(0) & '0';
        end if;
    end process;

    rst <= reset_sync(1);

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                sw_sync <= (others => '0');
            else
                sw_sync <= sw_sync(0) & sw0;
            end if;
        end if;
    end process;

    -- A stable press produces one command; holding a button does not repeat.
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                btn_meta <= (others => '0');
                btn_sync <= (others => '0');
                btn_stable <= (others => '0');
                btn_pulse <= (others => '0');
                debounce_count <= (others => 0);
            else
                btn_meta <= btn_second & btn_minute & btn_hour;
                btn_sync <= btn_meta;
                btn_pulse <= (others => '0');
                for i in 0 to 2 loop
                    if btn_sync(i) = btn_stable(i) then
                        debounce_count(i) <= 0;
                    elsif debounce_count(i) = DEBOUNCE_CYCLES - 1 then
                        btn_stable(i) <= btn_sync(i);
                        debounce_count(i) <= 0;
                        btn_pulse(i) <= btn_sync(i);
                    else
                        debounce_count(i) <= debounce_count(i) + 1;
                    end if;
                end loop;
            end if;
        end if;
    end process;

    rtc_inst : entity work.rtc_ds3231
        generic map (
            QUARTER_CYCLES => I2C_QUARTER_CYCLES
        )
        port map (
            clk         => clk,
            rst         => rst,
            read_start  => rtc_start,
            write_start => rtc_write,
            set_hours => set_hours,
            set_minutes => set_minutes,
            set_seconds => set_seconds,
            seconds_bcd => seconds_bcd,
            minutes_bcd => minutes_bcd,
            hours_bcd   => hours_bcd,
            busy        => rtc_busy,
            valid       => rtc_valid,
            error       => rtc_error,
            SCL         => rtc_scl,
            SDA         => rtc_sda
        );

    display_inst : entity work.max7219_display
        generic map (
            FRAME_CYCLES => FRAME_CYCLES
        )
        port map (
            clk         => clk,
            rst         => rst,
            mode        => sw_sync(1),
            hours_bcd   => hours_bcd,
            minutes_bcd => minutes_bcd,
            seconds_bcd => seconds_bcd,
            DIN         => max_din,
            SCLK        => max_sclk,
            CS          => max_cs
        );

    -- Doc ngay sau reset, sau do doc lap lai
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                rtc_start     <= '0';
                rtc_write <= '0';
                adjust_pending <= 0;
                set_hours <= (others => '0');
                set_minutes <= (others => '0');
                set_seconds <= (others => '0');
                poll_state    <= REQUEST_READ;
                poll_counter  <= 0;
                time_received <= '0';

            else
                rtc_start <= '0';
                rtc_write <= '0';

                if adjust_pending = 0 then
                    if btn_pulse(0) = '1' then
                        adjust_pending <= 1;
                    elsif btn_pulse(1) = '1' then
                        adjust_pending <= 2;
                    elsif btn_pulse(2) = '1' then
                        adjust_pending <= 3;
                    end if;
                end if;

                if rtc_valid = '1' then
                    time_received <= '1';
                end if;

                case poll_state is

                    when REQUEST_READ =>
                        if adjust_pending /= 0 and time_received = '1' then
                            set_hours <= hours_bcd;
                            set_minutes <= minutes_bcd;
                            set_seconds <= seconds_bcd;
                            case adjust_pending is
                                when 1 => set_hours <= increment_bcd(hours_bcd, 23);
                                when 2 => set_minutes <= increment_bcd(minutes_bcd, 59);
                                when others => set_seconds <= x"00";
                            end case;
                            adjust_pending <= 0;
                            rtc_write <= '1';
                        else
                            rtc_start <= '1';
                        end if;
                        poll_state <= WAIT_BUSY;

                    when WAIT_BUSY =>
                        -- Cho module RTC nhan yeu cau
                        if rtc_busy = '1' then
                            poll_state <= WAIT_RESULT;
                        end if;

                    when WAIT_RESULT =>
                        -- Ket thuc khi doc thanh cong
                        -- hoac khi thiet bi khong tra ACK
                        if rtc_busy = '0' then
                            poll_counter <= 0;
                            poll_state <= POLL_WAIT;
                        end if;

                    when POLL_WAIT =>
                        if adjust_pending /= 0 or poll_counter = RTC_POLL_CYCLES - 1 then
                            poll_counter <= 0;
                            poll_state <= REQUEST_READ;
                        else
                            poll_counter <= poll_counter + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;

    led(0) <= sw_sync(1);
    led(1) <= time_received;
    led(2) <= rtc_busy;
    led(3) <= rtc_error;

end Behavioral;
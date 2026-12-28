----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:36:37 PM
-- Design Name: 
-- Module Name: rtc_ds3231 - Behavioral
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

entity rtc_ds3231 is
    generic (
        QUARTER_CYCLES : positive := 250
    );

    port (
        clk        : in std_logic;
        rst        : in std_logic;

        -- Keo HIGH mot chu ky clk de yeu cau doc
        read_start : in std_logic;

        -- Ket qua BCD, gio theo dinh dang 24 gio
        seconds_bcd : out std_logic_vector(7 downto 0);
        minutes_bcd : out std_logic_vector(7 downto 0);
        hours_bcd   : out std_logic_vector(7 downto 0);

        busy       : out std_logic;
        valid      : out std_logic;
        error      : out std_logic;

        SCL        : inout std_logic;
        SDA        : inout std_logic;

        write_start : in std_logic := '0';
        set_hours   : in std_logic_vector(7 downto 0) := x"00";
        set_minutes : in std_logic_vector(7 downto 0) := x"00";
        set_seconds : in std_logic_vector(7 downto 0) := x"00"
    );
end rtc_ds3231;

architecture Behavioral of rtc_ds3231 is

    type state_type is (IDLE, ISSUE, WAIT_DONE);
    signal state : state_type := IDLE;

    signal step : integer range 0 to 8 := 0;

    signal i2c_start    : std_logic := '0';
    signal i2c_command  : std_logic_vector(1 downto 0) := "00";
    signal i2c_tx       : std_logic_vector(7 downto 0)
                         := (others => '0');
    signal i2c_rx       : std_logic_vector(7 downto 0);
    signal i2c_read_ack : std_logic := '0';
    signal i2c_ack_ok   : std_logic;
    signal i2c_done     : std_logic;

    signal seconds_temp : std_logic_vector(7 downto 0)
                          := (others => '0');
    signal minutes_temp : std_logic_vector(7 downto 0)
                          := (others => '0');
    signal hours_temp   : std_logic_vector(7 downto 0)
                          := (others => '0');

    signal seconds_reg : std_logic_vector(7 downto 0)
                         := (others => '0');
    signal minutes_reg : std_logic_vector(7 downto 0)
                         := (others => '0');
    signal hours_reg   : std_logic_vector(7 downto 0)
                         := (others => '0');

    signal writing   : std_logic := '0';
    signal failed    : std_logic := '0';
    signal valid_reg : std_logic := '0';
    signal error_reg : std_logic := '0';

    -- Chuyen thanh ghi gio DS3231 sang BCD 24 gio
    function hour_to_24 (
        value : std_logic_vector(7 downto 0)
    ) return std_logic_vector is
        variable hour_value : integer range 0 to 31;
        variable result     : std_logic_vector(7 downto 0);
    begin
        if value(6) = '0' then
            -- DS3231 dang o che do 24 gio
            return "00" & value(5 downto 0);
        end if;

        -- DS3231 dang o che do 12 gio
        hour_value :=
            to_integer(unsigned(value(3 downto 0)));

        if value(4) = '1' then
            hour_value := hour_value + 10;
        end if;

        if hour_value = 12 then
            hour_value := 0;
        end if;

        -- Bit 5: 1 = PM, 0 = AM
        if value(5) = '1' then
            hour_value := hour_value + 12;
        end if;

        result(7 downto 4) :=
            std_logic_vector(to_unsigned(hour_value / 10, 4));

        result(3 downto 0) :=
            std_logic_vector(to_unsigned(hour_value mod 10, 4));

        return result;
    end function;

begin

    seconds_bcd <= seconds_reg;
    minutes_bcd <= minutes_reg;
    hours_bcd   <= hours_reg;

    valid <= valid_reg;
    error <= error_reg;

    busy <= '0' when state = IDLE else '1';

    i2c_inst : entity work.i2c_master
        generic map (
            QUARTER_CYCLES => QUARTER_CYCLES
        )
        port map (
            clk      => clk,
            rst      => rst,
            start    => i2c_start,
            command  => i2c_command,
            tx_data  => i2c_tx,
            read_ack => i2c_read_ack,
            rx_data  => i2c_rx,
            ack_ok   => i2c_ack_ok,
            busy     => open,
            done     => i2c_done,
            SCL      => SCL,
            SDA      => SDA
        );

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state        <= IDLE;
                step         <= 0;
                i2c_start    <= '0';
                i2c_command  <= "00";
                i2c_tx       <= (others => '0');
                i2c_read_ack <= '0';

                seconds_temp <= (others => '0');
                minutes_temp <= (others => '0');
                hours_temp   <= (others => '0');

                seconds_reg  <= (others => '0');
                minutes_reg  <= (others => '0');
                hours_reg    <= (others => '0');

                writing      <= '0';
                failed       <= '0';
                valid_reg    <= '0';
                error_reg    <= '0';

            else
                i2c_start <= '0';
                valid_reg <= '0';

                case state is

                    when IDLE =>
                        if write_start = '1' then
                            step <= 0;
                            failed <= '0';
                            error_reg <= '0';
                            writing <= '1';
                            hours_temp <= set_hours;
                            minutes_temp <= set_minutes;
                            seconds_temp <= set_seconds;
                            state <= ISSUE;
                        elsif read_start = '1' then
                            writing <= '0';
                            step      <= 0;
                            failed    <= '0';
                            error_reg <= '0';
                            state     <= ISSUE;
                        end if;

                    when ISSUE =>
                        i2c_read_ack <= '0';

                        if writing = '1' then
                            case step is
                                when 0 => i2c_command <= "00";
                                when 1 =>
                                    i2c_command <= "10";
                                    i2c_tx <= x"D0";
                                when 2 =>
                                    i2c_command <= "10";
                                    i2c_tx <= x"00";
                                when 3 =>
                                    i2c_command <= "10";
                                    i2c_tx <= seconds_temp;
                                when 4 =>
                                    i2c_command <= "10";
                                    i2c_tx <= minutes_temp;
                                when 5 =>
                                    i2c_command <= "10";
                                    i2c_tx <= "00" & hours_temp(5 downto 0);
                                when others => i2c_command <= "01";
                            end case;
                        else
                        case step is
                            when 0 =>
                                -- START
                                i2c_command <= "00";

                            when 1 =>
                                -- Dia chi 0x68 + bit WRITE
                                i2c_command <= "10";
                                i2c_tx <= x"D0";

                            when 2 =>
                                -- Con tro thanh ghi: giay
                                i2c_command <= "10";
                                i2c_tx <= x"00";

                            when 3 =>
                                -- Repeated START
                                i2c_command <= "00";

                            when 4 =>
                                -- Dia chi 0x68 + bit READ
                                i2c_command <= "10";
                                i2c_tx <= x"D1";

                            when 5 =>
                                -- Doc giay, tra ACK
                                i2c_command <= "11";
                                i2c_read_ack <= '1';

                            when 6 =>
                                -- Doc phut, tra ACK
                                i2c_command <= "11";
                                i2c_read_ack <= '1';

                            when 7 =>
                                -- Doc gio, tra NACK
                                i2c_command <= "11";
                                i2c_read_ack <= '0';

                            when 8 =>
                                -- STOP
                                i2c_command <= "01";
                        end case;

                        end if;
                        i2c_start <= '1';
                        state <= WAIT_DONE;

                    when WAIT_DONE =>
                        if i2c_done = '1' then

                            -- Kiem tra ACK cua cac byte gui
                            if ((writing = '0' and
                                 (step = 1 or step = 2 or step = 4)) or
                                (writing = '1' and step >= 1 and step <= 5))
                               and i2c_ack_ok = '0' then
                                failed <= '1';
                                step <= 8;
                                state <= ISSUE;

                            elsif step = 8 then
                                state <= IDLE;

                                if failed = '0' then
                                    seconds_reg <= seconds_temp;
                                    minutes_reg <= minutes_temp;
                                    hours_reg <=
                                        hour_to_24(hours_temp);

                                    valid_reg <= '1';
                                    error_reg <= '0';
                                else
                                    error_reg <= '1';
                                end if;

                            else
                                if writing = '0' then
                                case step is
                                    when 5 =>
                                        seconds_temp <=
                                            '0' & i2c_rx(6 downto 0);

                                    when 6 =>
                                        minutes_temp <=
                                            '0' & i2c_rx(6 downto 0);

                                    when 7 =>
                                        hours_temp <= i2c_rx;

                                    when others =>
                                        null;
                                end case;

                                end if;
                                if writing = '1' and step = 5 then
                                    step <= 8;
                                else
                                    step <= step + 1;
                                end if;
                                state <= ISSUE;
                            end if;

                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
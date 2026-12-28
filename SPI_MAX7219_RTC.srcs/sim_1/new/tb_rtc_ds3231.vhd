----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:39:10 PM
-- Design Name: 
-- Module Name: tb_rtc_ds3231 - Behavioral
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

entity tb_rtc_ds3231 is
end tb_rtc_ds3231;

architecture Behavioral of tb_rtc_ds3231 is

    signal clk        : std_logic := '0';
    signal rst        : std_logic := '1';
    signal read_start : std_logic := '0';

    signal seconds_bcd : std_logic_vector(7 downto 0);
    signal minutes_bcd : std_logic_vector(7 downto 0);
    signal hours_bcd   : std_logic_vector(7 downto 0);

    signal busy  : std_logic;
    signal valid : std_logic;
    signal error : std_logic;

    signal SCL : std_logic;
    signal SDA : std_logic;

    signal slave_low  : std_logic := '0';
    signal slave_done : boolean := false;
    signal completed  : boolean := false;

begin

    clk <= not clk after 5 ns;

    -- Dien tro keo len gia lap
    SCL <= 'H';
    SDA <= 'H';

    SDA <= '0' when slave_low = '1' else 'Z';

    uut : entity work.rtc_ds3231
        generic map (
            QUARTER_CYCLES => 250
        )
        port map (
            clk         => clk,
            rst         => rst,
            read_start  => read_start,
            seconds_bcd => seconds_bcd,
            minutes_bcd => minutes_bcd,
            hours_bcd   => hours_bcd,
            busy        => busy,
            valid       => valid,
            error       => error,
            SCL         => SCL,
            SDA         => SDA
        );

    -- Dieu khien va kiem tra ket qua
    process

        procedure request_read is
        begin
            wait until falling_edge(clk);
            read_start <= '1';

            wait until falling_edge(clk);
            read_start <= '0';
        end procedure;

    begin
        wait for 100 ns;
        wait until falling_edge(clk);
        rst <= '0';

        -- Lan 1: doc thanh cong 21:35:08
        request_read;

        wait until rising_edge(valid);
        wait for 1 ns;

        assert hours_bcd = x"21"
               and minutes_bcd = x"35"
               and seconds_bcd = x"08"
            report "FAIL: expected time 21:35:08"
            severity failure;

        assert error = '0' and busy = '0'
            report "FAIL: invalid status after successful read"
            severity failure;

        report "RTC READ 21:35:08 PASSED"
            severity note;

        wait for 10 us;

        -- Lan 2: slave khong tra ACK
        request_read;

        wait until rising_edge(error);
        wait for 1 ns;

        assert valid = '0' and busy = '0'
            report "FAIL: invalid status after NACK"
            severity failure;

        -- Loi doc khong duoc ghi de ket qua cu
        assert hours_bcd = x"21"
               and minutes_bcd = x"35"
               and seconds_bcd = x"08"
            report "FAIL: previous time was overwritten"
            severity failure;

        wait for 1 us;

        assert slave_done
            report "FAIL: slave sequence did not finish"
            severity failure;

        assert to_X01(SCL) = '1'
               and to_X01(SDA) = '1'
            report "FAIL: bus not released after STOP"
            severity failure;

        completed <= true;

        report "RTC DS3231 TEST PASSED"
            severity note;

        wait;
    end process;

    -- Mo hinh DS3231
    process

        procedure wait_start is
        begin
            wait until falling_edge(SDA)
                       and to_X01(SCL) = '1';
        end procedure;

        procedure wait_stop is
        begin
            wait until rising_edge(SDA)
                       and to_X01(SCL) = '1';
        end procedure;

        procedure receive_byte (
            constant expected_byte : in std_logic_vector(7 downto 0);
            constant send_ack      : in boolean
        ) is
            variable received : std_logic_vector(7 downto 0);
        begin
            for bit_index in 7 downto 0 loop
                wait until rising_edge(SCL);
                received(bit_index) := to_X01(SDA);
            end loop;

            assert received = expected_byte
                report "FAIL: incorrect address or register pointer"
                severity failure;

            wait until falling_edge(SCL);

            if send_ack then
                slave_low <= '1';
            else
                slave_low <= '0';
            end if;

            wait until rising_edge(SCL);
            wait until falling_edge(SCL);

            slave_low <= '0';
        end procedure;

        procedure send_byte (
            constant value        : in std_logic_vector(7 downto 0);
            constant expected_ack : in std_logic
        ) is
        begin
            for bit_index in 7 downto 0 loop
                slave_low <= not value(bit_index);

                wait until rising_edge(SCL);
                wait until falling_edge(SCL);
            end loop;

            slave_low <= '0';

            wait until rising_edge(SCL);

            assert to_X01(SDA) = expected_ack
                report "FAIL: incorrect master ACK or NACK"
                severity failure;

            wait until falling_edge(SCL);
        end procedure;

    begin
        -- Giao dich doc thanh cong
        wait_start;

        -- Dia chi WRITE va con tro thanh ghi 00
        receive_byte(x"D0", true);
        receive_byte(x"00", true);

        -- Repeated START va dia chi READ
        wait_start;
        receive_byte(x"D1", true);

        -- Giay, phut, gio
        -- Master ACK hai byte dau, NACK byte cuoi
        send_byte(x"08", '0');
        send_byte(x"35", '0');
        send_byte(x"21", '1');

        wait_stop;

        -- Giao dich thu hai: tu choi dia chi
        wait_start;
        receive_byte(x"D0", false);

        wait_stop;

        slave_done <= true;
        wait;
    end process;

    -- Phat hien giao dich bi treo
    process
    begin
        wait for 1 ms;

        assert completed
            report "TIMEOUT: RTC test did not finish"
            severity failure;

        wait;
    end process;

end Behavioral;
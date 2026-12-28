----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 10:08:30 PM
-- Design Name: 
-- Module Name: tb_top - Behavioral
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

entity tb_top is
end tb_top;

architecture Behavioral of tb_top is

    signal clk       : std_logic := '0';
    signal btn_reset : std_logic := '1';
    signal sw0       : std_logic := '0';

    signal max_din  : std_logic;
    signal max_sclk : std_logic;
    signal max_cs   : std_logic;

    signal rtc_scl : std_logic;
    signal rtc_sda : std_logic;
    signal led    : std_logic_vector(3 downto 0);

    signal slave_low : std_logic := '0';
    signal completed : boolean := false;

    signal rtc_read_count : natural := 0;

    type letter_rows is array (0 to 7) of
        std_logic_vector(7 downto 0);

    constant F_IMAGE : letter_rows := (
        x"7E", x"40", x"40", x"7C",
        x"40", x"40", x"40", x"00"
    );

    type time_rows is array (0 to 7) of
        std_logic_vector(63 downto 0);

    constant TIME_IMAGE : time_rows := (
        x"381000787C003838",
        x"4430100440104444",
        x"0410100440104C44",
        x"0810003878005438",
        x"1010100404106444",
        x"2010100404104444",
        x"7C38007878003838",
        x"0000000000000000"
    );

begin

    -- Dung clock sau khi kiem tra thanh cong
    clk <= not clk after 5 ns when not completed else '0';

    rtc_scl <= 'H';
    rtc_sda <= 'H';

    rtc_sda <= '0' when slave_low = '1' else 'Z';

    uut : entity work.top
        generic map (
            -- Chi tang toc cho mo phong
            FRAME_CYCLES       => 1000,
            RTC_POLL_CYCLES    => 10_000,
            I2C_QUARTER_CYCLES => 25
        )
        port map (
            clk       => clk,
            btn_reset => btn_reset,
            sw0       => sw0,
            max_din   => max_din,
            max_sclk  => max_sclk,
            max_cs    => max_cs,
            rtc_scl   => rtc_scl,
            rtc_sda   => rtc_sda,
            led       => led
        );

    process
    begin
        wait for 100 ns;
        wait until falling_edge(clk);
        btn_reset <= '0';
        wait;
    end process;

    -- Gia lap DS3231, tra ve 21:35:08 moi lan doc
    process

        procedure wait_start is
        begin
            wait until falling_edge(rtc_sda)
                       and to_X01(rtc_scl) = '1';
        end procedure;

        procedure receive_byte (
            constant wanted : in std_logic_vector(7 downto 0)
        ) is
            variable received : std_logic_vector(7 downto 0);
        begin
            for bit_index in 7 downto 0 loop
                wait until rising_edge(rtc_scl);
                received(bit_index) := to_X01(rtc_sda);
            end loop;

            assert received = wanted
                report "FAIL: incorrect RTC address or register"
                severity failure;

            wait until falling_edge(rtc_scl);
            slave_low <= '1';

            wait until rising_edge(rtc_scl);
            wait until falling_edge(rtc_scl);
            slave_low <= '0';
        end procedure;

        procedure send_byte (
            constant value        : in std_logic_vector(7 downto 0);
            constant expected_ack : in std_logic
        ) is
        begin
            for bit_index in 7 downto 0 loop
                slave_low <= not value(bit_index);

                wait until rising_edge(rtc_scl);
                wait until falling_edge(rtc_scl);
            end loop;

            slave_low <= '0';

            wait until rising_edge(rtc_scl);

            assert to_X01(rtc_sda) = expected_ack
                report "FAIL: incorrect RTC ACK or NACK"
                severity failure;

            wait until falling_edge(rtc_scl);
        end procedure;

    begin
        loop
            wait_start;

            receive_byte(x"D0");
            receive_byte(x"00");

            wait_start;
            receive_byte(x"D1");

            send_byte(x"08", '0');
            send_byte(x"35", '0');
            send_byte(x"21", '1');

            wait until rising_edge(rtc_sda)
                       and to_X01(rtc_scl) = '1';

            rtc_read_count <= rtc_read_count + 1;
        end loop;
    end process;

    -- Kiem tra du lieu thuc su gui ra MAX7219
    process

        procedure check_command (
            constant wanted : in std_logic_vector(15 downto 0)
        ) is
            variable received : std_logic_vector(15 downto 0);
            variable edges    : natural;
        begin
            wait until falling_edge(max_cs);

            received := (others => '0');
            edges := 0;

            loop
                wait on max_sclk, max_cs;

                if rising_edge(max_sclk) then
                    received := received(14 downto 0) & max_din;
                    edges := edges + 1;
                end if;

                exit when rising_edge(max_cs);
            end loop;

            assert edges = 16
                report "FAIL: incorrect SPI clock count"
                severity failure;

            assert received = wanted
                report "FAIL: incorrect SPI command or image"
                severity failure;
        end procedure;

        procedure check_frame (
            constant position : in integer;
            constant show_time : in boolean
        ) is
            variable pixels : std_logic_vector(7 downto 0);
            variable source : integer;
        begin
            for row in 0 to 7 loop
                pixels := (others => '0');

                for col in 0 to 7 loop
                    source := position + col - 8;

                    if show_time then
                        if source >= 0 and source < 64 then
                            pixels(7 - col) :=
                                TIME_IMAGE(row)(63 - source);
                        end if;
                    else
                        if source >= 0 and source < 8 then
                            pixels(7 - col) :=
                                F_IMAGE(row)(7 - source);
                        end if;
                    end if;
                end loop;

                check_command(
                    std_logic_vector(to_unsigned(row + 1, 8))
                    & pixels
                );
            end loop;
        end procedure;

    begin
        check_command(x"0C00");
        check_command(x"0F00");
        check_command(x"0900");
        check_command(x"0B07");
        check_command(x"0A03");

        check_frame(0, false);
        check_command(x"0C01");

        assert led(1) = '1' and led(3) = '0'
            report "FAIL: RTC time not received successfully"
            severity failure;

        -- Kiem tra F dang di vao man hinh
        for position in 1 to 8 loop
            check_frame(position, false);
        end loop;

        assert led(0) = '0'
            report "FAIL: incorrect F mode indicator"
            severity failure;

        report "TOP F MODE TEST PASSED"
            severity note;

        -- Chuyen SW0 sang che do gio
        wait until falling_edge(clk);
        sw0 <= '1';

        -- Vi tri phai bat dau lai tu khung trong
        check_frame(0, true);

        -- Kiem tra toan bo vong gio chay
        for position in 1 to 71 loop
            check_frame(position, true);
        end loop;

        check_frame(0, true);

        assert led(0) = '1'
               and led(1) = '1'
               and led(3) = '0'
            report "FAIL: incorrect status LEDs"
            severity failure;

        assert rtc_read_count >= 2
            report "FAIL: RTC polling did not repeat"
            severity failure;

        report "TOP RTC AND TIME DISPLAY TEST PASSED"
            severity note;

        -- Chuyen lai sang F
        wait until falling_edge(clk);
        sw0 <= '0';

        check_frame(0, false);

        for position in 1 to 8 loop
            check_frame(position, false);
        end loop;

        assert led(0) = '0'
            report "FAIL: switching back to F failed"
            severity failure;

        completed <= true;

        report "TOP SYSTEM TEST PASSED"
            severity note;

        wait;
    end process;

    process
    begin
        wait for 20 ms;

        assert completed
            report "TIMEOUT: top system test did not finish"
            severity failure;

        wait;
    end process;

end Behavioral;
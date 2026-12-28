----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:56:54 PM
-- Design Name: 
-- Module Name: tb_max7219_display - Behavioral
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

entity tb_max7219_display is
end tb_max7219_display;

architecture Behavioral of tb_max7219_display is

    signal clk  : std_logic := '0';
    signal rst  : std_logic := '1';
    signal mode : std_logic := '0';

    signal hours_bcd   : std_logic_vector(7 downto 0) := x"21";
    signal minutes_bcd : std_logic_vector(7 downto 0) := x"35";
    signal seconds_bcd : std_logic_vector(7 downto 0) := x"08";

    signal DIN  : std_logic;
    signal SCLK : std_logic;
    signal CS   : std_logic;

    signal completed : boolean := false;

    type letter_rows is array (0 to 7) of
        std_logic_vector(7 downto 0);

    constant F_IMAGE : letter_rows := (
        x"7E", x"40", x"40", x"7C",
        x"40", x"40", x"40", x"00"
    );

    type time_rows is array (0 to 7) of
        std_logic_vector(63 downto 0);

    -- Anh tham chieu cua chuoi 21:35:08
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

    clk <= not clk after 5 ns;

    uut : entity work.max7219_display
        generic map (
            -- Rut ngan thoi gian giu khung khi mo phong
            FRAME_CYCLES => 1000
        )
        port map (
            clk         => clk,
            rst         => rst,
            mode        => mode,
            hours_bcd   => hours_bcd,
            minutes_bcd => minutes_bcd,
            seconds_bcd => seconds_bcd,
            DIN         => DIN,
            SCLK        => SCLK,
            CS          => CS
        );

    process
    begin
        wait for 100 ns;
        wait until falling_edge(clk);
        rst <= '0';
        wait;
    end process;

    process

        -- Doc mot lenh SPI va doi chieu ket qua
        procedure check_command (
            constant expected : in std_logic_vector(15 downto 0)
        ) is
            variable received : std_logic_vector(15 downto 0);
            variable edges    : natural;
        begin
            wait until falling_edge(CS);

            received := (others => '0');
            edges := 0;

            loop
                wait on SCLK, CS;

                if rising_edge(SCLK) then
                    received := received(14 downto 0) & DIN;
                    edges := edges + 1;
                end if;

                exit when rising_edge(CS);
            end loop;

            assert edges = 16
                report "FAIL: incorrect SCLK count"
                severity failure;

            assert received = expected
                report "FAIL: SPI command or pixel data mismatch"
                severity failure;
        end procedure;

        -- Kiem tra 8 lenh ghi hang cua mot khung
        procedure check_frame (
            constant position : in integer;
            constant show_time : in boolean
        ) is
            variable pixels   : std_logic_vector(7 downto 0);
            variable expected : std_logic_vector(15 downto 0);
            variable source   : integer;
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

                expected :=
                    std_logic_vector(to_unsigned(row + 1, 8))
                    & pixels;

                check_command(expected);
            end loop;
        end procedure;

    begin
        -- Kiem tra 5 lenh cau hinh
        check_command(x"0C00");
        check_command(x"0F00");
        check_command(x"0900");
        check_command(x"0B07");
        check_command(x"0A03");

        -- Khung dau tien trong, sau do bat hien thi
        check_frame(0, false);
        check_command(x"0C01");

        report "MAX7219 CONFIG TEST PASSED"
            severity note;

        -- Chu F di qua man hinh
        for position in 1 to 15 loop
            check_frame(position, false);
        end loop;

        -- Quay lai khung trong
        check_frame(0, false);

        report "MAX7219 SCROLL F TEST PASSED"
            severity note;

        -- Doi che do trong luc bo dieu khien cho khung moi
        wait until falling_edge(clk);
        mode <= '1';

        -- Khi doi che do, vi tri phai bat dau lai tu 0
        check_frame(0, true);

        -- Kiem tra toan bo chuoi gio
        for position in 1 to 71 loop
            check_frame(position, true);
        end loop;

        -- Kiem tra lap lai
        check_frame(0, true);

        completed <= true;

        report "MAX7219 DISPLAY TEST PASSED"
            severity note;

        wait;
    end process;

    process
    begin
        wait for 20 ms;

        assert completed
            report "TIMEOUT: MAX7219 display test did not finish"
            severity failure;

        wait;
    end process;

end Behavioral;

----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:50:37 PM
-- Design Name: 
-- Module Name: tb_scroll_display - Behavioral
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

entity tb_scroll_display is
end tb_scroll_display;

architecture Behavioral of tb_scroll_display is

    signal clk        : std_logic := '0';
    signal rst        : std_logic := '1';
    signal mode       : std_logic := '0';
    signal next_frame : std_logic := '0';

    signal hours_bcd   : std_logic_vector(7 downto 0) := x"21";
    signal minutes_bcd : std_logic_vector(7 downto 0) := x"35";
    signal seconds_bcd : std_logic_vector(7 downto 0) := x"08";

    signal row_index : integer range 0 to 7 := 0;
    signal row_data  : std_logic_vector(7 downto 0);

    signal completed : boolean := false;

    type letter_rows is array (0 to 7) of
        std_logic_vector(7 downto 0);

    constant F_IMAGE : letter_rows := (
        x"7E", x"40", x"40", x"7C",
        x"40", x"40", x"40", x"00"
    );

    -- Anh tham chieu cua chuoi 21:35:08
    -- Moi byte la mot hang cua mot ky tu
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

    clk <= not clk after 5 ns;

    uut : entity work.scroll_display
        port map (
            clk         => clk,
            rst         => rst,
            mode        => mode,
            next_frame  => next_frame,
            hours_bcd   => hours_bcd,
            minutes_bcd => minutes_bcd,
            seconds_bcd => seconds_bcd,
            row_index   => row_index,
            row_data    => row_data
        );

    process

        procedure advance_frame is
        begin
            wait until falling_edge(clk);
            next_frame <= '1';

            wait until falling_edge(clk);
            next_frame <= '0';

            wait for 1 ns;
        end procedure;

        procedure check_frame (
            constant position : in integer;
            constant show_time : in boolean
        ) is
            variable expected : std_logic_vector(7 downto 0);
            variable source   : integer;
        begin
            for row in 0 to 7 loop
                row_index <= row;

                -- Cho cac tin hieu qua font_rom on dinh
                wait for 1 ns;

                expected := (others => '0');

                for col in 0 to 7 loop
                    source := position + col - 8;

                    if show_time then
                        if source >= 0 and source < 64 then
                            expected(7 - col) :=
                                TIME_IMAGE(row)(63 - source);
                        end if;
                    else
                        if source >= 0 and source < 8 then
                            expected(7 - col) :=
                                F_IMAGE(row)(7 - source);
                        end if;
                    end if;
                end loop;

                assert row_data = expected
                    report "Image mismatch: position="
                           & integer'image(position)
                           & ", row=" & integer'image(row)
                    severity failure;
            end loop;
        end procedure;

    begin
        wait for 100 ns;
        wait until falling_edge(clk);
        rst <= '0';

        wait for 1 ns;

        -- Kiem tra du 16 vi tri cua chu F
        for position in 0 to 15 loop
            check_frame(position, false);
            advance_frame;
        end loop;

        -- Sau vi tri 15 phai quay lai vi tri 0
        check_frame(0, false);

        report "SCROLL F IMAGE TEST PASSED"
            severity note;

        -- Chuyen sang che do hien thi gio
        wait until falling_edge(clk);
        mode <= '1';

        wait until falling_edge(clk);
        wait for 1 ns;

        -- Thay doi dau vao sau khi da chot gio.
        -- Hinh trong vong nay van phai la 21:35:08.
        hours_bcd   <= x"00";
        minutes_bcd <= x"00";
        seconds_bcd <= x"00";

        -- Kiem tra du 72 vi tri cua chuoi gio
        for position in 0 to 71 loop
            check_frame(position, true);
            advance_frame;
        end loop;

        -- Khung dau vong moi la khung trong
        check_frame(0, true);

        -- Den vi tri 8: ky tu dau tien hien tron ven.
        -- Gio moi da duoc chot la 00:00:00.
        for position in 1 to 8 loop
            advance_frame;
        end loop;

        for row in 0 to 7 loop
            row_index <= row;
            wait for 1 ns;

            -- Chu so 0 theo mau trong font_rom
            case row is
                when 0 | 6 =>
                    assert row_data = x"38"
                        report "New time update mismatch"
                        severity failure;

                when 1 | 5 =>
                    assert row_data = x"44"
                        report "New time update mismatch"
                        severity failure;

                when 2 =>
                    assert row_data = x"4C"
                        report "New time update mismatch"
                        severity failure;

                when 3 =>
                    assert row_data = x"54"
                        report "New time update mismatch"
                        severity failure;

                when 4 =>
                    assert row_data = x"64"
                        report "New time update mismatch"
                        severity failure;

                when 7 =>
                    assert row_data = x"00"
                        report "New time update mismatch"
                        severity failure;
            end case;
        end loop;

        report "SCROLL TIME IMAGE TEST PASSED"
            severity note;

        -- Chuyen lai sang F: phai ve khung trong
        wait until falling_edge(clk);
        mode <= '0';

        wait until falling_edge(clk);
        wait for 1 ns;

        check_frame(0, false);

        completed <= true;

        report "SCROLL DISPLAY TEST PASSED"
            severity note;

        wait;
    end process;

    process
    begin
        wait for 10 us;

        assert completed
            report "TIMEOUT: scroll display test did not finish"
            severity failure;

        wait;
    end process;

end Behavioral;
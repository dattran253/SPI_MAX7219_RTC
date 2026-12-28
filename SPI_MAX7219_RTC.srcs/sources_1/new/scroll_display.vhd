----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:49:24 PM
-- Design Name: 
-- Module Name: scroll_display - Behavioral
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

entity scroll_display is
    port (
        clk : in std_logic;
        rst : in std_logic;

        -- 0: chu F, 1: gio HH:MM:SS
        mode : in std_logic;

        -- Xung mot chu ky: dich hinh them mot cot
        next_frame : in std_logic;

        hours_bcd   : in std_logic_vector(7 downto 0);
        minutes_bcd : in std_logic_vector(7 downto 0);
        seconds_bcd : in std_logic_vector(7 downto 0);

        -- Chon hang can gui len MAX7219
        row_index : in integer range 0 to 7;

        row_data : out std_logic_vector(7 downto 0)
    );
end scroll_display;

architecture Behavioral of scroll_display is

    type code_array is array (0 to 7) of
        std_logic_vector(3 downto 0);

    type row_array is array (0 to 7) of
        std_logic_vector(7 downto 0);

    signal codes     : code_array;
    signal font_rows : row_array;

    signal position : integer range 0 to 71 := 0;
    signal mode_reg : std_logic := '0';

    -- Giu nguyen gio trong mot vong chay
    signal hours_reg   : std_logic_vector(7 downto 0)
                         := (others => '0');
    signal minutes_reg : std_logic_vector(7 downto 0)
                         := (others => '0');
    signal seconds_reg : std_logic_vector(7 downto 0)
                         := (others => '0');

begin

    -- Moi cot man hinh co the thuoc mot ky tu khac nhau
    font_instances : for col in 0 to 7 generate
    begin
        font_inst : entity work.font_rom
            port map (
                char_code => codes(col),
                row_index => row_index,
                row_data  => font_rows(col)
            );
    end generate;

    -- Dieu khien vi tri cua cua so 8 cot
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                position   <= 0;
                mode_reg   <= '0';
                hours_reg  <= (others => '0');
                minutes_reg <= (others => '0');
                seconds_reg <= (others => '0');

            elsif mode /= mode_reg then
                mode_reg <= mode;
                position <= 0;

                hours_reg   <= hours_bcd;
                minutes_reg <= minutes_bcd;
                seconds_reg <= seconds_bcd;

            elsif next_frame = '1' then

                if (mode_reg = '0' and position = 15)
                   or (mode_reg = '1' and position = 71) then
                    position <= 0;

                    hours_reg   <= hours_bcd;
                    minutes_reg <= minutes_bcd;
                    seconds_reg <= seconds_bcd;
                else
                    position <= position + 1;
                end if;

            end if;
        end if;
    end process;

    -- Xac dinh ky tu ung voi tung cot man hinh
    process(position, mode_reg,
            hours_reg, minutes_reg, seconds_reg)
        variable source_col : integer;
        variable char_index : integer;
        variable length     : integer;
        variable code_value : std_logic_vector(3 downto 0);
    begin
        if mode_reg = '0' then
            length := 8;
        else
            length := 64;
        end if;

        for col in 0 to 7 loop
            source_col := position + col - 8;
            code_value := x"C";  -- Khoang trang

            if source_col >= 0 and source_col < length then

                if mode_reg = '0' then
                    code_value := x"B";  -- Chu F

                else
                    char_index := source_col / 8;

                    case char_index is
                        when 0 =>
                            code_value := hours_reg(7 downto 4);

                        when 1 =>
                            code_value := hours_reg(3 downto 0);

                        when 2 =>
                            code_value := x"A";

                        when 3 =>
                            code_value := minutes_reg(7 downto 4);

                        when 4 =>
                            code_value := minutes_reg(3 downto 0);

                        when 5 =>
                            code_value := x"A";

                        when 6 =>
                            code_value := seconds_reg(7 downto 4);

                        when 7 =>
                            code_value := seconds_reg(3 downto 0);

                        when others =>
                            code_value := x"C";
                    end case;
                end if;
            end if;

            codes(col) <= code_value;
        end loop;
    end process;

    -- Lay dung diem anh cua tung cot
    process(position, mode_reg, font_rows)
        variable source_col : integer;
        variable bit_index  : integer range 0 to 7;
        variable length     : integer;
        variable pixels     : std_logic_vector(7 downto 0);
    begin
        pixels := (others => '0');

        if mode_reg = '0' then
            length := 8;
        else
            length := 64;
        end if;

        for col in 0 to 7 loop
            source_col := position + col - 8;

            if source_col >= 0 and source_col < length then
                bit_index := 7 - (source_col mod 8);
                pixels(7 - col) := font_rows(col)(bit_index);
            end if;
        end loop;

        row_data <= pixels;
    end process;

end Behavioral;

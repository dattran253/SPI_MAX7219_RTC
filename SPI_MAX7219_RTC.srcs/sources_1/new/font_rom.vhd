----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:45:59 PM
-- Design Name: 
-- Module Name: font_rom - Behavioral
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

entity font_rom is
    port (
        -- 0..9: chu so
        -- A: dau hai cham
        -- B: chu F
        -- C..F: khoang trang
        char_code : in std_logic_vector(3 downto 0);

        -- Chon hang 0..7 cua ky tu
        row_index : in integer range 0 to 7;

        -- 8 diem anh tren hang da chon
        row_data : out std_logic_vector(7 downto 0)
    );
end font_rom;

architecture Behavioral of font_rom is
begin

    process(char_code, row_index)
        -- Moi ky tu gom 7 hang, moi hang 8 bit
        variable glyph : std_logic_vector(55 downto 0);
    begin
        case char_code is

            when x"0" =>
                glyph := x"38444C54644438";

            when x"1" =>
                glyph := x"10301010101038";

            when x"2" =>
                glyph := x"3844040810207C";

            when x"3" =>
                glyph := x"78040438040478";

            when x"4" =>
                glyph := x"081828487C0808";

            when x"5" =>
                glyph := x"7C404078040478";

            when x"6" =>
                glyph := x"38404078444438";

            when x"7" =>
                glyph := x"7C040810202020";

            when x"8" =>
                glyph := x"38444438444438";

            when x"9" =>
                glyph := x"3844443C040438";

            when x"A" =>
                -- Dau :
                glyph := x"00101000101000";

            when x"B" =>
                -- Chu F
                glyph := x"7E40407C404040";

            when others =>
                glyph := (others => '0');

        end case;

        if row_index = 7 then
            -- Hang cuoi de trong
            row_data <= x"00";
        else
            row_data <= glyph(
                55 - row_index * 8 downto
                48 - row_index * 8
            );
        end if;
    end process;

end Behavioral;

----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:03:23 PM
-- Design Name: 
-- Module Name: spi_master - Behavioral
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

entity spi_master is
    Port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        start   : in  std_logic;
        data_in : in  std_logic_vector(15 downto 0);

        DIN     : out std_logic;
        SCLK    : out std_logic;
        CS      : out std_logic;
        busy    : out std_logic;
        done    : out std_logic
    );
end spi_master;

architecture Behavioral of spi_master is

    type state_type is (IDLE, SEND, LATCH);
    signal state : state_type := IDLE;

    signal shift_reg : std_logic_vector(15 downto 0)
                        := (others => '0');

    signal bit_count : integer range 0 to 15 := 0;
    signal div_count : integer range 0 to 49 := 0;

    signal phase : std_logic := '0';
    signal din_reg  : std_logic := '0';
    signal clk_reg  : std_logic := '0';
    signal cs_reg   : std_logic := '1';
    signal done_reg : std_logic := '0';

begin

    DIN  <= din_reg;
    SCLK <= clk_reg;
    CS   <= cs_reg;
    done <= done_reg;

    busy <= '0' when state = IDLE else '1';

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= IDLE;
                shift_reg <= (others => '0');
                bit_count <= 0;
                div_count <= 0;
                phase <= '0';
                din_reg <= '0';
                clk_reg <= '0';
                cs_reg <= '1';
                done_reg <= '0';

            else
                done_reg <= '0';

                case state is

                    when IDLE =>
                        cs_reg <= '1';
                        clk_reg <= '0';
                        div_count <= 0;
                        phase <= '0';

                        if start = '1' then
                            shift_reg <= data_in;
                            din_reg <= data_in(15);
                            bit_count <= 15;
                            cs_reg <= '0';
                            state <= SEND;
                        end if;

                    when SEND =>
                        if div_count = 49 then
                            div_count <= 0;

                            if phase = '0' then
                                -- Rising edge: MAX7219 samples DIN
                                clk_reg <= '1';
                                phase <= '1';
                            else
                                -- Falling edge: update DIN
                                clk_reg <= '0';
                                phase <= '0';

                                if bit_count = 0 then
                                    state <= LATCH;
                                else
                                    shift_reg <=
                                        shift_reg(14 downto 0) & '0';

                                    din_reg <= shift_reg(14);
                                    bit_count <= bit_count - 1;
                                end if;
                            end if;

                        else
                            div_count <= div_count + 1;
                        end if;

                    when LATCH =>
                        -- CS rises after final SPI clock
                        if div_count = 49 then
                            div_count <= 0;
                            cs_reg <= '1';
                            done_reg <= '1';
                            state <= IDLE;
                        else
                            div_count <= div_count + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;


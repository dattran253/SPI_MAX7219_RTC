----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:05:06 PM
-- Design Name: 
-- Module Name: tb_spi_master - Behavioral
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

entity tb_spi_master is
end tb_spi_master;

architecture Behavioral of tb_spi_master is

    signal clk     : std_logic := '0';
    signal rst     : std_logic := '1';
    signal start   : std_logic := '0';
    signal data_in : std_logic_vector(15 downto 0)
                     := x"0C01";

    signal DIN  : std_logic;
    signal SCLK : std_logic;
    signal CS   : std_logic;
    signal busy : std_logic;
    signal done : std_logic;

begin

    -- Clock 100 MHz: period = 10 ns
    clk <= not clk after 5 ns;

    uut: entity work.spi_master
        port map (
            clk     => clk,
            rst     => rst,
            start   => start,
            data_in => data_in,
            DIN     => DIN,
            SCLK    => SCLK,
            CS      => CS,
            busy    => busy,
            done    => done
        );

    process
        variable received : std_logic_vector(15 downto 0);
    begin
        wait for 100 ns;
        wait until rising_edge(clk);
        rst <= '0';

        wait until rising_edge(clk);
        start <= '1';

        wait until rising_edge(clk);
        start <= '0';

        -- Sample DIN on each SPI rising edge
        for i in 15 downto 0 loop
            wait until rising_edge(SCLK);
            received(i) := DIN;
        end loop;

        assert received = x"0C01"
            report "SPI data mismatch"
            severity error;

        wait until rising_edge(done);

        assert CS = '1'
            report "CS did not return HIGH"
            severity error;

        report "SPI TEST PASSED"
            severity note;

        wait;
    end process;

end Behavioral;




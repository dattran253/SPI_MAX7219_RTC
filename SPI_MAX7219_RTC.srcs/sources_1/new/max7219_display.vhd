----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:55:46 PM
-- Design Name: 
-- Module Name: max7219_display - Behavioral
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

entity max7219_display is
    generic (
        -- Clock 100 MHz: giu moi khung khoang 0,1 giay
        FRAME_CYCLES : positive := 10_000_000
    );

    port (
        clk : in std_logic;
        rst : in std_logic;

        -- 0: chu F chay, 1: gio chay
        mode : in std_logic;

        hours_bcd   : in std_logic_vector(7 downto 0);
        minutes_bcd : in std_logic_vector(7 downto 0);
        seconds_bcd : in std_logic_vector(7 downto 0);

        DIN  : out std_logic;
        SCLK : out std_logic;
        CS   : out std_logic
    );
end max7219_display;

architecture Behavioral of max7219_display is

    type state_type is (
        CONFIG_ISSUE,
        CONFIG_WAIT,
        PREPARE_FRAME,
        SETTLE_FRAME,
        ROW_ISSUE,
        ROW_WAIT,
        ENABLE_ISSUE,
        ENABLE_WAIT,
        FRAME_WAIT
    );

    signal state : state_type := CONFIG_ISSUE;

    type config_array is array (0 to 4) of
        std_logic_vector(15 downto 0);

    constant CONFIG_WORDS : config_array := (
        x"0C00",  -- Tat hien thi khi cau hinh
        x"0F00",  -- Tat display test
        x"0900",  -- Khong giai ma BCD
        x"0B07",  -- Quet 8 hang
        x"0A03"   -- Do sang
    );

    signal config_index : integer range 0 to 4 := 0;
    signal row_index    : integer range 0 to 7 := 0;

    signal frame_counter : integer
                           range 0 to FRAME_CYCLES - 1 := 0;

    signal enabled       : std_logic := '0';
    signal frame_started : std_logic := '0';
    signal display_mode  : std_logic := '0';
    signal next_frame    : std_logic := '0';

    signal pixels : std_logic_vector(7 downto 0);

    signal spi_start : std_logic := '0';
    signal spi_data  : std_logic_vector(15 downto 0)
                       := (others => '0');
    signal spi_done  : std_logic;

begin

    image_inst : entity work.scroll_display
        port map (
            clk         => clk,
            rst         => rst,
            mode        => display_mode,
            next_frame  => next_frame,
            hours_bcd   => hours_bcd,
            minutes_bcd => minutes_bcd,
            seconds_bcd => seconds_bcd,
            row_index   => row_index,
            row_data    => pixels
        );

    spi_inst : entity work.spi_master
        port map (
            clk     => clk,
            rst     => rst,
            start   => spi_start,
            data_in => spi_data,
            DIN     => DIN,
            SCLK    => SCLK,
            CS      => CS,
            busy    => open,
            done    => spi_done
        );

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state         <= CONFIG_ISSUE;
                config_index  <= 0;
                row_index     <= 0;
                frame_counter <= 0;
                enabled       <= '0';
                frame_started <= '0';
                display_mode  <= '0';
                next_frame    <= '0';
                spi_start     <= '0';
                spi_data      <= (others => '0');

            else
                spi_start  <= '0';
                next_frame <= '0';

                case state is

                    when CONFIG_ISSUE =>
                        spi_data <= CONFIG_WORDS(config_index);
                        spi_start <= '1';
                        state <= CONFIG_WAIT;

                    when CONFIG_WAIT =>
                        if spi_done = '1' then
                            if config_index = 4 then
                                state <= PREPARE_FRAME;
                            else
                                config_index <= config_index + 1;
                                state <= CONFIG_ISSUE;
                            end if;
                        end if;

                    when PREPARE_FRAME =>
                        -- Chi doi che do o ranh gioi khung
                        display_mode <= mode;
                        row_index <= 0;

                        if frame_started = '1' then
                            next_frame <= '1';
                        end if;

                        frame_started <= '1';
                        state <= SETTLE_FRAME;

                    when SETTLE_FRAME =>
                        -- Cho scroll_display cap nhat vi tri
                        state <= ROW_ISSUE;

                    when ROW_ISSUE =>
                        spi_data <=
                            std_logic_vector(
                                to_unsigned(row_index + 1, 8)
                            ) & pixels;

                        spi_start <= '1';
                        state <= ROW_WAIT;

                    when ROW_WAIT =>
                        if spi_done = '1' then
                            if row_index = 7 then
                                if enabled = '0' then
                                    state <= ENABLE_ISSUE;
                                else
                                    frame_counter <= 0;
                                    state <= FRAME_WAIT;
                                end if;
                            else
                                row_index <= row_index + 1;
                                state <= ROW_ISSUE;
                            end if;
                        end if;

                    when ENABLE_ISSUE =>
                        spi_data <= x"0C01";
                        spi_start <= '1';
                        state <= ENABLE_WAIT;

                    when ENABLE_WAIT =>
                        if spi_done = '1' then
                            enabled <= '1';
                            frame_counter <= 0;
                            state <= FRAME_WAIT;
                        end if;

                    when FRAME_WAIT =>
                        if frame_counter = FRAME_CYCLES - 1 then
                            frame_counter <= 0;
                            state <= PREPARE_FRAME;
                        else
                            frame_counter <= frame_counter + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity max7219_ctrl is
    generic (
        -- Clock 100 MHz: 10.000.000 chu ky = 0,1 giay
        FRAME_CYCLES : positive := 10_000_000
    );

    Port (
        clk  : in  std_logic;
        rst  : in  std_logic;
        DIN  : out std_logic;
        SCLK : out std_logic;
        CS   : out std_logic
    );
end max7219_ctrl;

architecture Behavioral of max7219_ctrl is

    type state_type is (ISSUE, WAIT_DONE, FRAME_WAIT);
    signal state : state_type := ISSUE;

    type font_array is array (0 to 7) of
        std_logic_vector(7 downto 0);

    constant LETTER_F : font_array := (
        x"7E",
        x"40",
        x"40",
        x"7C",
        x"40",
        x"40",
        x"40",
        x"00"
    );

    signal command_index : integer range 0 to 13 := 0;
    signal position      : integer range -8 to 7 := -8;

    signal frame_counter : integer
                           range 0 to FRAME_CYCLES - 1 := 0;

    signal initialized : std_logic := '0';
    signal spi_start   : std_logic := '0';
    signal spi_data    : std_logic_vector(15 downto 0)
                        := (others => '0');
    signal spi_done    : std_logic;

    function shifted_row (
        row_data : std_logic_vector(7 downto 0);
        offset   : integer
    ) return std_logic_vector is
    begin
        if offset < 0 then
            return std_logic_vector(
                shift_right(unsigned(row_data), -offset)
            );
        else
            return std_logic_vector(
                shift_left(unsigned(row_data), offset)
            );
        end if;
    end function;

begin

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
        variable row_index : integer range 0 to 7;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state         <= ISSUE;
                command_index <= 0;
                position      <= -8;
                frame_counter <= 0;
                initialized   <= '0';
                spi_start     <= '0';
                spi_data      <= (others => '0');

            else
                spi_start <= '0';

                case state is

                    when ISSUE =>
                        case command_index is
                            when 0 =>
                                spi_data <= x"0C00";

                            when 1 =>
                                spi_data <= x"0F00";

                            when 2 =>
                                spi_data <= x"0900";

                            when 3 =>
                                spi_data <= x"0B07";

                            when 4 =>
                                spi_data <= x"0A03";

                            when 5 to 12 =>
                                row_index := command_index - 5;

                                spi_data <=
                                    std_logic_vector(
                                        to_unsigned(row_index + 1, 8)
                                    )
                                    & shifted_row(
                                        LETTER_F(row_index),
                                        position
                                    );

                            when 13 =>
                                spi_data <= x"0C01";
                        end case;

                        spi_start <= '1';
                        state <= WAIT_DONE;

                    when WAIT_DONE =>
                        if spi_done = '1' then

                            if command_index = 13 then
                                initialized   <= '1';
                                frame_counter <= 0;
                                state         <= FRAME_WAIT;

                            elsif command_index = 12
                                  and initialized = '1' then
                                frame_counter <= 0;
                                state         <= FRAME_WAIT;

                            else
                                command_index <= command_index + 1;
                                state <= ISSUE;
                            end if;

                        end if;

                    when FRAME_WAIT =>
                        if frame_counter = FRAME_CYCLES - 1 then
                            frame_counter <= 0;

                            if position = 7 then
                                position <= -8;
                            else
                                position <= position + 1;
                            end if;

                            -- Gui lai 8 hang cho khung hinh moi
                            command_index <= 5;
                            state <= ISSUE;

                        else
                            frame_counter <= frame_counter + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:31:10 PM
-- Design Name: 
-- Module Name: i2c_master - Behavioral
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

entity i2c_master is
    generic (
        -- Clock 100 MHz: moi pha dai 2,5 us
        -- Mot chu ky SCL gom 4 pha: khoang 100 kHz
        QUARTER_CYCLES : positive := 250
    );

    port (
        clk      : in std_logic;
        rst      : in std_logic;

        start    : in std_logic;

        -- 00: START
        -- 01: STOP
        -- 10: WRITE BYTE
        -- 11: READ BYTE
        command  : in std_logic_vector(1 downto 0);

        tx_data  : in std_logic_vector(7 downto 0);

        -- Khi doc: 1 = gui ACK, 0 = gui NACK
        read_ack : in std_logic;

        rx_data  : out std_logic_vector(7 downto 0);
        ack_ok   : out std_logic;
        busy     : out std_logic;
        done     : out std_logic;

        SCL      : inout std_logic;
        SDA      : inout std_logic
    );
end i2c_master;

architecture Behavioral of i2c_master is

    type state_type is (
        IDLE,
        START_CMD,
        STOP_CMD,
        WRITE_BYTE,
        WRITE_ACK,
        READ_BYTE,
        READ_ACK_BIT
    );

    signal state : state_type := IDLE;

    signal scl_low : std_logic := '0';
    signal sda_low : std_logic := '0';

    signal phase : integer range 0 to 3 := 0;
    signal timer : integer range 0 to QUARTER_CYCLES - 1 := 0;
    signal bit_index : integer range 0 to 7 := 7;

    signal tx_reg : std_logic_vector(7 downto 0)
                    := (others => '0');
    signal rx_reg : std_logic_vector(7 downto 0)
                    := (others => '0');

    signal read_ack_reg : std_logic := '0';
    signal ack_reg      : std_logic := '0';
    signal done_reg     : std_logic := '0';

    -- Two-stage synchronizers for external open-drain inputs.
    signal scl_sync : std_logic_vector(1 downto 0) := "11";
    signal sda_sync : std_logic_vector(1 downto 0) := "11";
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of scl_sync : signal is "TRUE";
    attribute ASYNC_REG of sda_sync : signal is "TRUE";

begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                scl_sync <= "11";
                sda_sync <= "11";
            else
                scl_sync <= scl_sync(0) & to_X01(SCL);
                sda_sync <= sda_sync(0) & to_X01(SDA);
            end if;
        end if;
    end process;


    -- Open-drain: chi keo LOW hoac tha duong day
    SCL <= '0' when scl_low = '1' else 'Z';
    SDA <= '0' when sda_low = '1' else 'Z';

    rx_data <= rx_reg;
    ack_ok  <= ack_reg;
    done    <= done_reg;

    busy <= '0' when state = IDLE else '1';

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state        <= IDLE;
                scl_low      <= '0';
                sda_low      <= '0';
                phase        <= 0;
                timer        <= 0;
                bit_index    <= 7;
                tx_reg       <= (others => '0');
                rx_reg       <= (others => '0');
                read_ack_reg <= '0';
                ack_reg      <= '0';
                done_reg     <= '0';

            else
                done_reg <= '0';

                if state = IDLE then
                    timer <= 0;
                    phase <= 0;

                    if start = '1' then
                        tx_reg       <= tx_data;
                        read_ack_reg <= read_ack;
                        bit_index    <= 7;

                        case command is
                            when "00" =>
                                state <= START_CMD;

                            when "01" =>
                                state <= STOP_CMD;

                            when "10" =>
                                ack_reg <= '0';
                                state <= WRITE_BYTE;

                            when others =>
                                rx_reg <= (others => '0');
                                state <= READ_BYTE;
                        end case;
                    end if;

                -- Cho SCL thuc su HIGH khi da tha day.
                -- Ho tro slave giu SCL LOW.
                elsif scl_low = '0'
                      and scl_sync(1) /= '1' then
                    timer <= 0;

                elsif timer < QUARTER_CYCLES - 1 then
                    timer <= timer + 1;

                else
                    timer <= 0;

                    if phase = 3 then
                        phase <= 0;
                    else
                        phase <= phase + 1;
                    end if;

                    case state is

                        when START_CMD =>
                            case phase is
                                when 0 =>
                                    scl_low <= '1';
                                    sda_low <= '0';

                                when 1 =>
                                    scl_low <= '0';

                                when 2 =>
                                    sda_low <= '1';

                                when 3 =>
                                    scl_low <= '1';
                                    done_reg <= '1';
                                    state <= IDLE;
                            end case;

                        when STOP_CMD =>
                            case phase is
                                when 0 =>
                                    scl_low <= '1';
                                    sda_low <= '1';

                                when 1 =>
                                    scl_low <= '0';

                                when 2 =>
                                    sda_low <= '0';

                                when 3 =>
                                    done_reg <= '1';
                                    state <= IDLE;
                            end case;

                        when WRITE_BYTE =>
                            case phase is
                                when 0 =>
                                    scl_low <= '1';
                                    sda_low <= not tx_reg(bit_index);

                                when 1 =>
                                    scl_low <= '0';

                                when 2 =>
                                    null;

                                when 3 =>
                                    scl_low <= '1';

                                    if bit_index = 0 then
                                        state <= WRITE_ACK;
                                    else
                                        bit_index <= bit_index - 1;
                                    end if;
                            end case;

                        when WRITE_ACK =>
                            case phase is
                                when 0 =>
                                    sda_low <= '0';

                                when 1 =>
                                    scl_low <= '0';

                                when 2 =>
                                    if sda_sync(1) = '0' then
                                        ack_reg <= '1';
                                    else
                                        ack_reg <= '0';
                                    end if;

                                when 3 =>
                                    scl_low <= '1';
                                    done_reg <= '1';
                                    state <= IDLE;
                            end case;

                        when READ_BYTE =>
                            case phase is
                                when 0 =>
                                    scl_low <= '1';
                                    sda_low <= '0';

                                when 1 =>
                                    scl_low <= '0';

                                when 2 =>
                                    rx_reg(bit_index) <= sda_sync(1);

                                when 3 =>
                                    scl_low <= '1';

                                    if bit_index = 0 then
                                        state <= READ_ACK_BIT;
                                    else
                                        bit_index <= bit_index - 1;
                                    end if;
                            end case;

                        when READ_ACK_BIT =>
                            case phase is
                                when 0 =>
                                    sda_low <= read_ack_reg;

                                when 1 =>
                                    scl_low <= '0';

                                when 2 =>
                                    null;

                                when 3 =>
                                    scl_low <= '1';
                                    sda_low <= '0';
                                    done_reg <= '1';
                                    state <= IDLE;
                            end case;

                        when others =>
                            state <= IDLE;

                    end case;
                end if;
            end if;
        end if;
    end process;

end Behavioral;

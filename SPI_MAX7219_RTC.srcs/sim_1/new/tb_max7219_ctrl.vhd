library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_max7219_ctrl is
end tb_max7219_ctrl;

architecture Behavioral of tb_max7219_ctrl is

    signal clk       : std_logic := '0';
    signal rst       : std_logic := '1';
    signal DIN       : std_logic;
    signal SCLK      : std_logic;
    signal CS        : std_logic;
    signal completed : boolean := false;

    type font_array is array (0 to 7) of
        std_logic_vector(7 downto 0);

    constant LETTER_F : font_array := (
        x"7E", x"40", x"40", x"7C",
        x"40", x"40", x"40", x"00"
    );

begin

    clk <= not clk after 5 ns;

    uut : entity work.max7219_ctrl
        generic map (
            -- Rut ngan thoi gian cho de mo phong
            FRAME_CYCLES => 1000
        )
        port map (
            clk  => clk,
            rst  => rst,
            DIN  => DIN,
            SCLK => SCLK,
            CS   => CS
        );

    process
    begin
        wait for 100 ns;
        wait until falling_edge(clk);
        rst <= '0';
        wait;
    end process;

    process
        variable expected : std_logic_vector(15 downto 0);
        variable row_data : std_logic_vector(7 downto 0);

        procedure check_command (
            constant wanted : in std_logic_vector(15 downto 0)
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
                report "Incorrect SCLK count"
                severity failure;

            assert received = wanted
                report "SPI command or image data mismatch"
                severity failure;
        end procedure;

    begin
        -- Kiem tra cau hinh MAX7219
        check_command(x"0C00");
        check_command(x"0F00");
        check_command(x"0900");
        check_command(x"0B07");
        check_command(x"0A03");

        -- Khung dau tien trong: position = -8
        for row in 0 to 7 loop
            expected :=
                std_logic_vector(to_unsigned(row + 1, 8))
                & x"00";

            check_command(expected);
        end loop;

        -- Bat hien thi
        check_command(x"0C01");

        -- Kiem tra chu F di qua man hinh,
        -- roi quay ve khung trong de lap lai
        for position in -7 to 8 loop
            for row in 0 to 7 loop

                if position = 8 then
                    row_data := x"00";

                elsif position < 0 then
                    row_data := std_logic_vector(
                        shift_right(
                            unsigned(LETTER_F(row)),
                            -position
                        )
                    );

                else
                    row_data := std_logic_vector(
                        shift_left(
                            unsigned(LETTER_F(row)),
                            position
                        )
                    );
                end if;

                expected :=
                    std_logic_vector(to_unsigned(row + 1, 8))
                    & row_data;

                check_command(expected);
            end loop;
        end loop;

        completed <= true;

        report "SCROLLING F TEST PASSED"
            severity note;

        wait;
    end process;

    -- Phat hien truong hop bo dieu khien bi treo
    process
    begin
        wait for 3 ms;

        assert completed
            report "TIMEOUT: scrolling test did not finish"
            severity failure;

        wait;
    end process;

end Behavioral;
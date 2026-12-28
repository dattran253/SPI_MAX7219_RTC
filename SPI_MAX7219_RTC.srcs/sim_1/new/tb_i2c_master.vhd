----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/01/2026 09:33:42 PM
-- Design Name: 
-- Module Name: tb_i2c_master - Behavioral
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

entity tb_i2c_master is
end tb_i2c_master;

architecture Behavioral of tb_i2c_master is

    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal start    : std_logic := '0';
    signal command  : std_logic_vector(1 downto 0) := "00";
    signal tx_data  : std_logic_vector(7 downto 0) := x"00";
    signal read_ack : std_logic := '0';

    signal rx_data : std_logic_vector(7 downto 0);
    signal ack_ok  : std_logic;
    signal busy    : std_logic;
    signal done    : std_logic;

    signal SCL : std_logic;
    signal SDA : std_logic;

    signal slave_low  : std_logic := '0';
    signal slave_done : boolean := false;
    signal completed  : boolean := false;

begin

    clk <= not clk after 5 ns;

    -- Gia lap dien tro keo len cua bus I2C
    SCL <= 'H';
    SDA <= 'H';

    -- Slave cung chi keo LOW hoac tha day
    SDA <= '0' when slave_low = '1' else 'Z';

    uut : entity work.i2c_master
        generic map (
            QUARTER_CYCLES => 250
        )
        port map (
            clk      => clk,
            rst      => rst,
            start    => start,
            command  => command,
            tx_data  => tx_data,
            read_ack => read_ack,
            rx_data  => rx_data,
            ack_ok   => ack_ok,
            busy     => busy,
            done     => done,
            SCL      => SCL,
            SDA      => SDA
        );

    -- Phat lenh cho master
    process

        procedure issue (
            constant cmd : in std_logic_vector(1 downto 0)
        ) is
        begin
            wait until falling_edge(clk);
            command <= cmd;
            start <= '1';

            wait until falling_edge(clk);
            start <= '0';

            wait until rising_edge(done);
        end procedure;

    begin
        wait for 100 ns;
        wait until falling_edge(clk);
        rst <= '0';

        -- START
        issue("00");

        -- Gui A5, slave phai tra ACK
        tx_data <= x"A5";
        issue("10");

        assert ack_ok = '1'
            report "FAIL: slave ACK was not detected"
            severity failure;

        -- Doc 3C va gui NACK de ket thuc doc
        read_ack <= '0';
        issue("11");

        assert rx_data = x"3C"
            report "FAIL: received byte is not 3C"
            severity failure;

        -- STOP
        issue("01");

        wait for 1 us;

        assert to_X01(SCL) = '1'
               and to_X01(SDA) = '1'
            report "FAIL: bus not released after STOP"
            severity failure;

        assert slave_done
            report "FAIL: slave transaction did not finish"
            severity failure;

        completed <= true;

        report "I2C MASTER TEST PASSED"
            severity note;

        wait;
    end process;

    -- Mo hinh slave don gian
    process
        variable received : std_logic_vector(7 downto 0);
        constant reply    : std_logic_vector(7 downto 0)
                            := x"3C";
    begin
        -- START: SDA xuong LOW khi SCL dang HIGH
        wait until falling_edge(SDA)
                   and to_X01(SCL) = '1';

        -- Nhan 8 bit tu master
        for bit_index in 7 downto 0 loop
            wait until rising_edge(SCL);
            received(bit_index) := to_X01(SDA);
        end loop;

        assert received = x"A5"
            report "FAIL: slave did not receive A5"
            severity failure;

        -- Tra ACK o xung thu 9
        wait until falling_edge(SCL);
        slave_low <= '1';

        wait until rising_edge(SCL);
        wait until falling_edge(SCL);
        slave_low <= '0';

        -- Gui byte 3C ve master
        for bit_index in 7 downto 0 loop
            slave_low <= not reply(bit_index);

            wait until rising_edge(SCL);
            wait until falling_edge(SCL);
        end loop;

        -- Tha SDA de master gui ACK/NACK
        slave_low <= '0';

        wait until rising_edge(SCL);

        assert to_X01(SDA) = '1'
            report "FAIL: master did not send NACK"
            severity failure;

        wait until falling_edge(SCL);

        -- STOP: SDA len HIGH khi SCL dang HIGH
        wait until rising_edge(SDA)
                   and to_X01(SCL) = '1';

        slave_done <= true;
        wait;
    end process;

    -- Bao loi neu giao dich bi treo
    process
    begin
        wait for 300 us;

        assert completed
            report "TIMEOUT: I2C test did not finish"
            severity failure;

        wait;
    end process;

end Behavioral;

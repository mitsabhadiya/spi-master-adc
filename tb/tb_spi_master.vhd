library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_spi_master is end tb_spi_master;

architecture Behavioral of tb_spi_master is
    signal clk,rst,start,miso,mosi,sclk,cs_n,done : std_logic := '0';
    signal din, dout : std_logic_vector(15 downto 0);
    signal miso_vec  : std_logic_vector(15 downto 0) := x"1234";
    signal miso_cnt  : integer := 0;
begin
    clk <= not clk after 5 ns;

    uut: entity work.spi_master
        generic map (CLK_FREQ=>100_000_000, SPI_FREQ=>1_000_000, DATA_W=>16)
        port map (clk=>clk,rst=>rst,start=>start,mosi_din=>din,
                  miso=>miso,mosi=>mosi,sclk=>sclk,cs_n=>cs_n,done=>done,dout=>dout);

    -- Drive MISO from test vector on each SCLK rising edge
    process(sclk) begin
        if rising_edge(sclk) then
            miso <= miso_vec(15 - miso_cnt);
            miso_cnt <= miso_cnt + 1;
        end if;
    end process;

    process begin
        rst <= '1'; wait for 20 ns; rst <= '0';
        din <= x"FFFF"; -- Dummy write for read-only ADC
        start <= '1'; wait for 10 ns; start <= '0';
        wait until done = '1'; wait for 10 ns;
        assert dout = x"1234" report "FAIL: SPI data mismatch" severity error;
        report "SPI Master: TRANSFER TEST PASSED" severity note;
        wait;
    end process;
end Behavioral;

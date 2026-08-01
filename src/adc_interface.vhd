library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Strips leading null bit from 16-bit SPI frame and extracts 10-bit result
entity adc_interface is
    Port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        start    : out std_logic;
        spi_done : in  std_logic;
        spi_data : in  std_logic_vector(15 downto 0);
        adc_val  : out std_logic_vector(9 downto 0);
        adc_valid: out std_logic
    );
end adc_interface;

architecture Behavioral of adc_interface is
    signal trigger_cnt : integer range 0 to 999 := 0;
begin
    -- Generate periodic start pulse
    process(clk) begin
        if rising_edge(clk) then
            if rst = '1' then trigger_cnt <= 0; start <= '0';
            elsif trigger_cnt = 999 then trigger_cnt <= 0; start <= '1';
            else trigger_cnt <= trigger_cnt + 1; start <= '0';
            end if;
        end if;
    end process;

    -- Extract result on SPI done
    process(clk) begin
        if rising_edge(clk) then
            if rst = '1' then adc_valid <= '0'; adc_val <= (others=>'0');
            elsif spi_done = '1' then
                -- Bits [13:4] carry the 10-bit result (SAR ADC frame format)
                adc_val   <= spi_data(13 downto 4);
                adc_valid <= '1';
            else
                adc_valid <= '0';
            end if;
        end if;
    end process;
end Behavioral;

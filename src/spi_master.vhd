library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity spi_master is
    generic (
        CLK_FREQ : integer := 100_000_000;
        SPI_FREQ : integer := 1_000_000;
        DATA_W   : integer := 16
    );
    Port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        start    : in  std_logic;
        mosi_din : in  std_logic_vector(DATA_W-1 downto 0);
        miso     : in  std_logic;
        mosi     : out std_logic;
        sclk     : out std_logic;
        cs_n     : out std_logic;
        done     : out std_logic;
        dout     : out std_logic_vector(DATA_W-1 downto 0)
    );
end spi_master;

architecture Behavioral of spi_master is
    constant DIVIDER : integer := CLK_FREQ / (2 * SPI_FREQ);
    type state_t is (IDLE, CS_LOW, TRANSFER, CS_HIGH, DONE_ST);
    signal state    : state_t := IDLE;
    signal clk_cnt  : unsigned(15 downto 0) := (others=>'0');
    signal bit_cnt  : unsigned(4 downto 0)  := (others=>'0');
    signal shift_tx : std_logic_vector(DATA_W-1 downto 0) := (others=>'0');
    signal shift_rx : std_logic_vector(DATA_W-1 downto 0) := (others=>'0');
    signal sclk_r   : std_logic := '0';
begin
    sclk <= sclk_r;

    process(clk) begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= IDLE; cs_n <= '1'; sclk_r <= '0';
                mosi  <= '1'; done  <= '0';
            else
                done <= '0';
                case state is
                    when IDLE =>
                        cs_n   <= '1'; sclk_r <= '0'; mosi <= '1';
                        clk_cnt <= (others=>'0'); bit_cnt <= (others=>'0');
                        if start = '1' then
                            shift_tx <= mosi_din;
                            state    <= CS_LOW;
                            cs_n     <= '0';
                        end if;

                    when CS_LOW =>
                        clk_cnt <= clk_cnt + 1;
                        if clk_cnt = DIVIDER - 1 then
                            clk_cnt <= (others=>'0');
                            mosi    <= shift_tx(DATA_W-1);
                            state   <= TRANSFER;
                        end if;

                    when TRANSFER =>
                        clk_cnt <= clk_cnt + 1;
                        if clk_cnt = DIVIDER - 1 then
                            clk_cnt <= (others=>'0');
                            sclk_r  <= not sclk_r;
                            if sclk_r = '0' then
                                -- Rising SCLK: sample MISO
                                shift_rx <= shift_rx(DATA_W-2 downto 0) & miso;
                            else
                                -- Falling SCLK: shift MOSI
                                if bit_cnt = DATA_W - 1 then
                                    state <= CS_HIGH;
                                    cs_n  <= '1';
                                else
                                    bit_cnt  <= bit_cnt + 1;
                                    shift_tx <= shift_tx(DATA_W-2 downto 0) & '0';
                                    mosi     <= shift_tx(DATA_W-2);
                                end if;
                            end if;
                        end if;

                    when CS_HIGH =>
                        clk_cnt <= clk_cnt + 1;
                        if clk_cnt = DIVIDER - 1 then
                            state <= DONE_ST;
                        end if;

                    when DONE_ST =>
                        dout  <= shift_rx;
                        done  <= '1';
                        state <= IDLE;

                    when others => state <= IDLE;
                end case;
            end if;
        end if;
    end process;
end Behavioral;

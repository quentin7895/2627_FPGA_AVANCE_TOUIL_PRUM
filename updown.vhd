library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity updown is
    generic (
        G_WIDTH         : positive := 10;
        G_FILTER_CYCLES : positive := 50000;
        G_MAX           : natural  := 1023;
        G_INIT          : natural  := 0
    );
    port (
        i_clk       : in  std_logic;
        i_rst_n     : in  std_logic;
        i_left_ch_a : in  std_logic;
        i_left_ch_b : in  std_logic;
        o_value     : out std_logic_vector(G_WIDTH - 1 downto 0)
    );
end entity updown;

architecture rtl of updown is
    signal r_a_meta       : std_logic := '0';
    signal r_a_sync       : std_logic := '0';
    signal r_b_meta       : std_logic := '0';
    signal r_b_sync       : std_logic := '0';
    signal r_a_filtered   : std_logic := '0';
    signal r_b_filtered   : std_logic := '0';
    signal r_ab_previous  : std_logic_vector(1 downto 0) := "00";
    signal r_a_filter_cnt : natural range 0 to G_FILTER_CYCLES - 1 := 0;
    signal r_b_filter_cnt : natural range 0 to G_FILTER_CYCLES - 1 := 0;
    signal r_value        : unsigned(G_WIDTH - 1 downto 0) := to_unsigned(G_INIT, G_WIDTH);
begin
    process(i_clk, i_rst_n)
    begin
        if (i_rst_n = '0') then
            r_a_meta       <= '0';
            r_a_sync       <= '0';
            r_b_meta       <= '0';
            r_b_sync       <= '0';
            r_a_filtered   <= '0';
            r_b_filtered   <= '0';
            r_ab_previous  <= "00";
            r_a_filter_cnt <= 0;
            r_b_filter_cnt <= 0;
            r_value        <= to_unsigned(G_INIT, G_WIDTH);
        elsif rising_edge(i_clk) then
            -- Synchronisation 2 bascules (anti-metastabilite)
            r_a_meta <= i_left_ch_a;
            r_a_sync <= r_a_meta;
            r_b_meta <= i_left_ch_b;
            r_b_sync <= r_b_meta;

            -- Filtre anti-rebond sur voie A
            if r_a_sync = r_a_filtered then
                r_a_filter_cnt <= 0;
            elsif r_a_filter_cnt = G_FILTER_CYCLES - 1 then
                r_a_filtered   <= r_a_sync;
                r_a_filter_cnt <= 0;
            else
                r_a_filter_cnt <= r_a_filter_cnt + 1;
            end if;

            -- Filtre anti-rebond sur voie B
            if r_b_sync = r_b_filtered then
                r_b_filter_cnt <= 0;
            elsif r_b_filter_cnt = G_FILTER_CYCLES - 1 then
                r_b_filtered   <= r_b_sync;
                r_b_filter_cnt <= 0;
            else
                r_b_filter_cnt <= r_b_filter_cnt + 1;
            end if;

            -- Decodage quadrature avec bouclage entre 0 et G_MAX
            case r_ab_previous & r_a_filtered & r_b_filtered is
                when "0010" | "1101" =>
                    if r_value = to_unsigned(G_MAX, G_WIDTH) then
                        r_value <= (others => '0');
                    else
                        r_value <= r_value + 1;
                    end if;
                when "0001" | "1110" =>
                    if r_value = 0 then
                        r_value <= to_unsigned(G_MAX, G_WIDTH);
                    else
                        r_value <= r_value - 1;
                    end if;
                when others =>
                    null;
            end case;

            r_ab_previous <= r_a_filtered & r_b_filtered;
        end if;
    end process;

    o_value <= std_logic_vector(r_value);
end architecture rtl;
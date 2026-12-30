library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity encoder is
    generic (
        N        : natural := 10;  -- taille du registre de position
        DIV_BITS : natural := 16   -- taille du compteur diviseur (16 bits : 0 a 65535)
    );
    port (
        i_clk   : in  std_logic;
        i_rst_n : in  std_logic;
        i_a     : in  std_logic;
        i_b     : in  std_logic;
        o_count : out unsigned(N-1 downto 0)
    );
end entity encoder;

architecture rtl of encoder is
    -- Compteur diviseur (0 a 2^DIV_BITS - 1) : produit le tick d'enable
    signal r_div    : unsigned(DIV_BITS-1 downto 0) := (others => '0');
    signal s_tick   : std_logic;

    -- Resynchronisation des entrees asynchrones (2 bascules, ajout de securite)
    signal r_a_meta : std_logic := '0';
    signal r_a_sync : std_logic := '0';
    signal r_b_meta : std_logic := '0';
    signal r_b_sync : std_logic := '0';

    -- Bascules D du schema : valeur precedente de A et B (Qa et Qb), actives au tick
    signal r_a_prev : std_logic := '0';
    signal r_b_prev : std_logic := '0';

    -- Registre de position (actif au tick)
    signal r_count  : unsigned(N-1 downto 0) := (others => '0');

    -- Detection de fronts et sens de rotation
    signal s_a_rise : std_logic;
    signal s_a_fall : std_logic;
    signal s_b_rise : std_logic;
    signal s_b_fall : std_logic;
    signal s_inc    : std_logic;
    signal s_dec    : std_logic;
begin
    -- Compteur diviseur
    process(i_clk, i_rst_n)
    begin
        if (i_rst_n = '0') then
            r_div <= (others => '0');
        elsif (rising_edge(i_clk)) then
            r_div <= r_div + 1;
        end if;
    end process;

    -- Tick : 1 pendant un cycle d'horloge quand le compteur atteint sa valeur max
    s_tick <= '1' when (r_div = (r_div'range => '1')) else '0';

    -- Resynchronisation de A et B (a chaque cycle d'horloge)
    process(i_clk, i_rst_n)
    begin
        if (i_rst_n = '0') then
            r_a_meta <= '0';
            r_a_sync <= '0';
            r_b_meta <= '0';
            r_b_sync <= '0';
        elsif (rising_edge(i_clk)) then
            r_a_meta <= i_a;
            r_a_sync <= r_a_meta;
            r_b_meta <= i_b;
            r_b_sync <= r_b_meta;
        end if;
    end process;

    -- Bascules D avec enable (tick) : memorisent A et B -> Qa et Qb
    process(i_clk, i_rst_n)
    begin
        if (i_rst_n = '0') then
            r_a_prev <= '0';
            r_b_prev <= '0';
        elsif (rising_edge(i_clk)) then
            if (s_tick = '1') then
                r_a_prev <= r_a_sync;
                r_b_prev <= r_b_sync;
            end if;
        end if;
    end process;

    -- Detection de fronts : valeur actuelle (r_x_sync) contre valeur au tick precedent (r_x_prev)
    s_a_rise <= r_a_sync and not r_a_prev;
    s_a_fall <= not r_a_sync and r_a_prev;
    s_b_rise <= r_b_sync and not r_b_prev;
    s_b_fall <= not r_b_sync and r_b_prev;

    -- Sens de rotation
    s_inc <= (s_a_rise and not r_b_sync) or (s_a_fall and r_b_sync);
    s_dec <= (s_b_rise and not r_a_sync) or (s_b_fall and r_a_sync);

    -- Registre de position, mis a jour uniquement au tick
    process(i_clk, i_rst_n)
    begin
        if (i_rst_n = '0') then
            r_count <= (others => '0');
        elsif (rising_edge(i_clk)) then
            if (s_tick = '1') then
                if (s_inc = '1') then
                    r_count <= r_count + 1;
                elsif (s_dec = '1') then
                    r_count <= r_count - 1;
                end if;
            end if;
        end if;
    end process;

    o_count <= r_count;
end architecture rtl;

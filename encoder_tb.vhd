library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity encoder_tb is
end entity encoder_tb;

architecture sim of encoder_tb is
    constant N      : natural := 10;
    constant T_STEP : time := 1 us;   -- durée d'un état de la quadrature

    signal s_clk   : std_logic := '0';
    signal s_rst_n : std_logic := '0';
    signal s_a     : std_logic := '0';
    signal s_b     : std_logic := '0';
    signal s_count : unsigned(N-1 downto 0);
begin
    s_clk <= not s_clk after 10 ns;   -- 50 MHz

    dut : entity work.encoder
        generic map (N => N, DIV_BITS => 4)   -- tick toutes les 16 horloges pour une simulation rapide
        port map (
            i_clk   => s_clk,
            i_rst_n => s_rst_n,
            i_a     => s_a,
            i_b     => s_b,
            o_count => s_count
        );

    stim : process
    begin
        wait for 100 ns;
        s_rst_n <= '1';
        wait for T_STEP;

        -- Rotation à droite : AB = 00 -> 10 -> 11 -> 01 -> 00 (3 périodes)
        for i in 1 to 3 loop
            s_a <= '1'; wait for T_STEP;
            s_b <= '1'; wait for T_STEP;
            s_a <= '0'; wait for T_STEP;
            s_b <= '0'; wait for T_STEP;
        end loop;
        -- Attendu : count = 6

        -- Rotation à gauche : AB = 00 -> 01 -> 11 -> 10 -> 00 (2 périodes)
        for i in 1 to 2 loop
            s_b <= '1'; wait for T_STEP;
            s_a <= '1'; wait for T_STEP;
            s_b <= '0'; wait for T_STEP;
            s_a <= '0'; wait for T_STEP;
        end loop;
        -- Attendu : count = 6 - 4 = 2

        wait for T_STEP;
        assert s_count = to_unsigned(2, N)
            report "Erreur de comptage" severity error;
        report "Fin de simulation";
        wait;
    end process;
end architecture sim;

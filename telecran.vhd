library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library pll;
use pll.all;

entity telecran is
    port (
        -- FPGA
        i_clk_50        : in    std_logic;

        -- HDMI
        io_hdmi_i2c_scl : inout std_logic;
        io_hdmi_i2c_sda : inout std_logic;
        o_hdmi_tx_clk   : out   std_logic;
        o_hdmi_tx_d     : out   std_logic_vector(23 downto 0);
        o_hdmi_tx_de    : out   std_logic;
        o_hdmi_tx_hs    : out   std_logic;
        i_hdmi_tx_int   : in    std_logic;
        o_hdmi_tx_vs    : out   std_logic;

        -- KEYs
        i_rst_n         : in    std_logic;

        -- LEDs
        o_leds          : out   std_logic_vector(9 downto 0);
        o_de10_leds     : out   std_logic_vector(7 downto 0);

        -- Coder
        i_left_ch_a     : in    std_logic;
        i_left_ch_b     : in    std_logic;
        i_left_pb       : in    std_logic;
        i_right_ch_a    : in    std_logic;
        i_right_ch_b    : in    std_logic;
        i_right_pb      : in    std_logic
    );
end entity telecran;

architecture rtl of telecran is
    component I2C_HDMI_Config
        port (
            iCLK        : in    std_logic;
            iRST_N      : in    std_logic;
            I2C_SCLK    : out   std_logic;
            I2C_SDAT    : inout std_logic;
            HDMI_TX_INT : in    std_logic
        );
    end component;

    component pll
        port (
            refclk   : in  std_logic;
            rst      : in  std_logic;
            outclk_0 : out std_logic;
            locked   : out std_logic
        );
    end component;

    component hdmi_controler
        generic (
            h_res  : positive := 720;
            v_res  : positive := 480;
            h_sync : positive := 61;
            h_fp   : positive := 58;
            h_bp   : positive := 18;
            v_sync : positive := 5;
            v_fp   : positive := 30;
            v_bp   : positive := 9
        );
        port (
            i_clk           : in  std_logic;
            i_rst_n         : in  std_logic;
            o_hdmi_hs       : out std_logic;
            o_hdmi_vs       : out std_logic;
            o_hdmi_de       : out std_logic;
            o_pixel_en      : out std_logic;
            o_pixel_address : out natural range 0 to (h_res * v_res - 1);
            o_x_counter     : out natural range 0 to (h_res - 1);
            o_y_counter     : out natural range 0 to (v_res - 1)
        );
    end component;

    component dpram
        generic (
            mem_size   : natural := 720 * 480;
            data_width : natural := 8
        );
        port (
            i_clk_a  : in  std_logic;
            i_clk_b  : in  std_logic;
            i_data_a : in  std_logic_vector(data_width - 1 downto 0);
            i_data_b : in  std_logic_vector(data_width - 1 downto 0);
            i_addr_a : in  natural range 0 to mem_size - 1;
            i_addr_b : in  natural range 0 to mem_size - 1;
            i_we_a   : in  std_logic := '1';
            i_we_b   : in  std_logic := '1';
            o_q_a    : out std_logic_vector(data_width - 1 downto 0);
            o_q_b    : out std_logic_vector(data_width - 1 downto 0)
        );
    end component;

    component updown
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
    end component;

    constant h_res      : natural  := 720;
    constant v_res      : natural  := 480;
    constant pixel_size : positive := 8;

    signal s_clk_27  : std_logic;
    signal s_rst_n   : std_logic;
    signal s_pll_rst : std_logic;

    signal s_x_counter : natural range 0 to (h_res - 1);
    signal s_y_counter : natural range 0 to (v_res - 1);

    signal s_pixel_x : std_logic_vector(9 downto 0);
    signal s_pixel_y : std_logic_vector(9 downto 0);

    signal s_pixel_address : natural range 0 to (h_res * v_res - 1);
    signal r_write_address : natural range 0 to (h_res * v_res - 1) := 0;
    signal r_write_en      : std_logic := '0';

    signal r_clear_active    : std_logic := '0';
    signal r_clear_address   : natural range 0 to (h_res * v_res - 1) := 0;
    signal r_draw_suppressed : std_logic := '0';
    signal r_clear_origin_x  : natural range 0 to 1023 := 0;
    signal r_clear_origin_y  : natural range 0 to 1023 := 0;

    signal s_write_address : natural range 0 to (h_res * v_res - 1);
    signal s_write_data    : std_logic_vector(0 downto 0);
    signal s_write_en      : std_logic;

    constant button_filter_cycles : positive := 50000;
    signal r_pb_meta         : std_logic := '1';
    signal r_pb_sync         : std_logic := '1';
    signal r_pb_filtered     : std_logic := '1';
    signal r_pb_previous     : std_logic := '1';
    signal r_pb_filter_count : natural range 0 to button_filter_cycles - 1 := 0;

    signal s_pos_x : natural range 0 to 1023;
    signal s_pos_y : natural range 0 to 1023;
    signal r_dx    : natural range 0 to pixel_size - 1 := 0;
    signal r_dy    : natural range 0 to pixel_size - 1 := 0;
    signal s_q_b   : std_logic_vector(0 downto 0);
begin
    o_leds        <= (others => '0');
    o_de10_leds   <= (others => '0');
    o_hdmi_tx_clk <= s_clk_27;
    s_pll_rst     <= not i_rst_n;

    s_pos_x <= to_integer(unsigned(s_pixel_x));
    s_pos_y <= to_integer(unsigned(s_pixel_y));

    s_write_address <= r_clear_address when r_clear_active = '1' else
                       r_write_address;
    s_write_data    <= "0" when r_clear_active = '1' else
                       "1";
    s_write_en      <= '1' when r_clear_active = '1' else
                       '0' when r_draw_suppressed = '1' else
                       r_write_en;

    -- Balayage du carre pixel_size x pixel_size autour de la position (s_pos_x, s_pos_y)
    process(s_clk_27, s_rst_n)
        variable v_x : natural;
        variable v_y : natural;
    begin
        if (s_rst_n = '0') then
            r_dx            <= 0;
            r_dy            <= 0;
            r_write_address <= 0;
            r_write_en      <= '0';
        elsif rising_edge(s_clk_27) then
            v_x := s_pos_x + r_dx;
            v_y := s_pos_y + r_dy;

            if (v_x < h_res) and (v_y < v_res) then
                r_write_address <= v_x + v_y * h_res;
                r_write_en      <= '1';
            else
                r_write_address <= 0;
                r_write_en      <= '0';
            end if;

            if (r_dx = pixel_size - 1) then
                r_dx <= 0;
                if (r_dy = pixel_size - 1) then
                    r_dy <= 0;
                else
                    r_dy <= r_dy + 1;
                end if;
            else
                r_dx <= r_dx + 1;
            end if;
        end if;
    end process;

    -- Anti-rebond sur i_left_pb et balayage d'effacement complet de la RAM
    process(s_clk_27, s_rst_n)
    begin
        if (s_rst_n = '0') then
            r_pb_meta         <= '1';
            r_pb_sync         <= '1';
            r_pb_filtered     <= '1';
            r_pb_previous     <= '1';
            r_pb_filter_count <= 0;
            r_clear_active    <= '0';
            r_clear_address   <= 0;
            r_draw_suppressed <= '0';
            r_clear_origin_x  <= 0;
            r_clear_origin_y  <= 0;
        elsif rising_edge(s_clk_27) then
            r_pb_meta     <= i_left_pb;
            r_pb_sync     <= r_pb_meta;
            r_pb_previous <= r_pb_filtered;

            if r_pb_sync = r_pb_filtered then
                r_pb_filter_count <= 0;
            elsif r_pb_filter_count = button_filter_cycles - 1 then
                r_pb_filtered     <= r_pb_sync;
                r_pb_filter_count <= 0;
            else
                r_pb_filter_count <= r_pb_filter_count + 1;
            end if;

            if (r_draw_suppressed = '1') and
               ((s_pos_x /= r_clear_origin_x) or (s_pos_y /= r_clear_origin_y)) then
                r_draw_suppressed <= '0';
            end if;

            if r_clear_active = '1' then
                if r_clear_address = h_res * v_res - 1 then
                    r_clear_active  <= '0';
                    r_clear_address <= 0;
                else
                    r_clear_address <= r_clear_address + 1;
                end if;
            elsif (r_pb_previous /= r_pb_filtered) then  -- appui ou relachement
                r_clear_active    <= '1';
                r_clear_address   <= 0;
                r_draw_suppressed <= '1';
                r_clear_origin_x  <= s_pos_x;
                r_clear_origin_y  <= s_pos_y;
            end if;
        end if;
    end process;

    framebuffer : component dpram
        generic map (
            mem_size   => h_res * v_res,
            data_width => 1
        )
        port map (
            i_clk_a  => s_clk_27,
            i_clk_b  => s_clk_27,
            i_data_a => s_write_data,
            i_data_b => "0",
            i_addr_a => s_write_address,
            i_addr_b => s_pixel_address,
            i_we_a   => s_write_en,
            i_we_b   => '0',
            o_q_a    => open,
            o_q_b    => s_q_b
        );

    o_hdmi_tx_d <= x"FFFFFF" when s_q_b(0) = '1' else x"000000";

    updown_x : component updown
        generic map (
            G_WIDTH         => 10,
            G_FILTER_CYCLES => 50000,
            G_MAX           => h_res - pixel_size,
            G_INIT          => h_res / 2
        )
        port map (
            i_clk       => s_clk_27,
            i_rst_n     => s_rst_n,
            i_left_ch_a => i_left_ch_a,
            i_left_ch_b => i_left_ch_b,
            o_value     => s_pixel_x
        );

    updown_y : component updown
        generic map (
            G_WIDTH         => 10,
            G_FILTER_CYCLES => 50000,
            G_MAX           => v_res - pixel_size,
            G_INIT          => v_res / 2
        )
        port map (
            i_clk       => s_clk_27,
            i_rst_n     => s_rst_n,
            i_left_ch_a => i_right_ch_a,
            i_left_ch_b => i_right_ch_b,
            o_value     => s_pixel_y
        );

    pll0 : component pll
        port map (
            refclk   => i_clk_50,
            rst      => s_pll_rst,
            outclk_0 => s_clk_27,
            locked   => s_rst_n
        );

    I2C_HDMI_Config0 : component I2C_HDMI_Config
        port map (
            iCLK        => i_clk_50,
            iRST_N      => i_rst_n,
            I2C_SCLK    => io_hdmi_i2c_scl,
            I2C_SDAT    => io_hdmi_i2c_sda,
            HDMI_TX_INT => i_hdmi_tx_int
        );

    hdmi_controler0 : component hdmi_controler
        generic map (
            h_res => h_res,
            v_res => v_res
        )
        port map (
            i_clk           => s_clk_27,
            i_rst_n         => s_rst_n,
            o_hdmi_hs       => o_hdmi_tx_hs,
            o_hdmi_vs       => o_hdmi_tx_vs,
            o_hdmi_de       => o_hdmi_tx_de,
            o_pixel_en      => open,
            o_pixel_address => s_pixel_address,
            o_x_counter     => s_x_counter,
            o_y_counter     => s_y_counter
        );
end architecture rtl;
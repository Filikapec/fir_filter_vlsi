library ieee;
use ieee.std_logic_1164.all;

entity Multiplier_MFA is
    generic (N : natural := 10);
    port (
        clk, reset : in  std_logic;
        a, b       : in  std_logic_vector(N-1 downto 0);
        z          : out std_logic_vector(2*N-1 downto 0)
    );
end Multiplier_MFA;

architecture structural of Multiplier_MFA is

    type vecN_t  is array (0 to N-1) of std_logic_vector(N-1 downto 0);
    type vecN1_t is array (0 to N-1) of std_logic_vector(N downto 0);

    signal a_r, b_r : vecN_t := (others => (others => '0'));

    signal zr : vecN1_t := (others => (others => '0'));
    
    signal cr : vecN1_t;

    signal sr : vecN_t := (others => (others => '0'));

begin

    in_delay : process (clk, reset)
    begin
        if reset = '1' then
            a_r <= (others => (others => '0'));
            b_r <= (others => (others => '0'));
        elsif rising_edge(clk) then
            a_r(1) <= a;
            b_r(1) <= b;
            for i in 2 to N-1 loop
                a_r(i) <= a_r(i-1);
                b_r(i) <= b_r(i-1);
            end loop;
        end if;
    end process;

    row0 : process (clk, reset)
    begin
        if reset = '1' then
            zr(0) <= (others => '0');
        elsif rising_edge(clk) then
            for j in 0 to N-1 loop
                zr(0)(j) <= a(0) and b(j);
            end loop;
            zr(0)(N) <= a(0) and b(N-1);            -- produzenje znaka
        end if;
    end process;

    gen_rows : for i in 1 to N-1 generate
        signal inv_s : std_logic;
        signal a_s   : std_logic;
        signal b_s   : std_logic_vector(N-1 downto 0);
    begin
        inv_s <= '1' when i = N-1 else '0';
        a_s   <= a_r(i)(i);
        b_s   <= b_r(i);

        gen_cells : for j in 0 to N generate
            signal b_bit, zin_bit, cin_bit : std_logic;
        begin
            lo_b : if j < N generate
                b_bit <= b_s(j);
            end generate;
            hi_b : if j = N generate
                b_bit <= b_s(N-1);
            end generate;

            lo_z : if j < N generate
                zin_bit <= zr(i-1)(j+1);
            end generate;
            hi_z : if j = N generate
                zin_bit <= zr(i-1)(N);
            end generate;

            first_c : if j = 0 generate
                cin_bit <= inv_s;
            end generate;
            next_c : if j > 0 generate
                cin_bit <= cr(i)(j-1);
            end generate;

            CELL : entity work.mfa_cell
                port map (
                    clk => clk, reset => reset,
                    b => b_bit, a => a_s, inv => inv_s,
                    zin => zin_bit, cin => cin_bit,
                    zout => zr(i)(j), cout => cr(i)(j));
        end generate;
    end generate;

    res_delay : process (clk, reset)
    begin
        if reset = '1' then
            sr <= (others => (others => '0'));
        elsif rising_edge(clk) then
            for i in 0 to N-2 loop
                sr(i)(0) <= zr(i)(0);
                for k in 1 to N-2 loop
                    if k <= N-2-i then
                        sr(i)(k) <= sr(i)(k-1);
                    end if;
                end loop;
            end loop;
        end if;
    end process;

    gen_low : for i in 0 to N-2 generate
        z(i) <= sr(i)(N-2-i);
    end generate;
    z(N-1) <= zr(N-1)(0);

    z(2*N-1 downto N) <= zr(N-1)(N downto 1);

end structural;

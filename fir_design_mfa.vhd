library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fir_design_mfa is
    generic (N : natural := 10);
    port (
        clk, reset : in  std_logic;
        xin        : in  std_logic_vector(N-1 downto 0);
        strobe     : in  std_logic;
        yout       : out std_logic_vector(N-1 downto 0)
    );
end fir_design_mfa;

architecture arch1 of fir_design_mfa is

    
    constant COEF_SCALE : real := 128.0;
    type real_array is array (0 to 15) of real;
    constant B_REAL : real_array := (
         0.003212582580815,  0.001451138176473, -0.009152125526467,
        -0.027502171725041, -0.019587755983159,  0.057330885918349,
         0.192192036074817,  0.302055410484213,  0.302055410484213,
         0.192192036074817,  0.057330885918349, -0.019587755983159,
        -0.027502171725041, -0.009152125526467,  0.001451138176473,
         0.003212582580815);

    type vec_array is array (0 to 15) of std_logic_vector(N-1 downto 0);

    function make_coeff return vec_array is
        variable r : vec_array;
    begin
        for i in 0 to 15 loop
            r(i) := std_logic_vector(to_signed(integer(COEF_SCALE * B_REAL(i)), N));
        end loop;
        return r;
    end function;

    constant coeff : vec_array := make_coeff;

    signal x_d : vec_array := (others => (others => '0'));

    constant IDLE : natural := N + 5;
    signal tc    : integer range 0 to N+5 := N + 5;
    signal cnt   : integer range 0 to 3 := 0;
    signal enacc : std_logic;
    signal enreg : std_logic;

    type vecN_4  is array (0 to 3) of std_logic_vector(N-1 downto 0);
    type vec2N_4 is array (0 to 3) of std_logic_vector(2*N-1 downto 0);
    signal mux_x, mux_c  : vecN_4;
    signal prod, prod_sh : vec2N_4;

    signal sig_a12, sig_a34, sig9, sig10 : std_logic_vector(2*N-1 downto 0);
    signal regA : std_logic_vector(2*N-1 downto 0) := (others => '0');
    signal co1, co2, co3, co4 : std_logic;

begin

    delay_line : process (clk, reset)
    begin
        if reset = '1' then
            x_d <= (others => (others => '0'));
        elsif rising_edge(clk) then
            if enreg = '1' then
                x_d(0) <= xin;
                for i in 1 to 15 loop
                    x_d(i) <= x_d(i-1);
                end loop;
            end if;
        end if;
    end process;

    gen_mul : for m in 0 to 3 generate
        mux_x(m) <= x_d(4*m + cnt);
        mux_c(m) <= coeff(4*m + cnt);

        MUL : entity work.Multiplier_MFA
            generic map (N => N)
            port map (clk => clk, reset => reset,
                      a => mux_x(m), b => mux_c(m), z => prod(m));

        prod_sh(m) <= (2*N-1 downto 2*N-3 => prod(m)(2*N-1)) & prod(m)(2*N-1 downto 3);
    end generate;

    AD1 : entity work.adder2n generic map (N => 2*N)
        port map (a => prod_sh(0), b => prod_sh(1), ci => '0', z => sig_a12, co => co1);
    AD2 : entity work.adder2n generic map (N => 2*N)
        port map (a => prod_sh(2), b => prod_sh(3), ci => '0', z => sig_a34, co => co2);
    AD3 : entity work.adder2n generic map (N => 2*N)
        port map (a => sig_a12, b => sig_a34, ci => '0', z => sig9, co => co3);
    AD4 : entity work.adder2n generic map (N => 2*N)
        port map (a => sig9, b => regA, ci => '0', z => sig10, co => co4);

    acc_reg : process (clk, reset)
    begin
        if reset = '1' then
            regA <= (others => '0');
        elsif rising_edge(clk) then
            if enreg = '1' then
                regA <= (others => '0');
            elsif enacc = '1' then
                regA <= sig10;
            end if;
        end if;
    end process;

    out_reg : process (clk, reset)
    begin
        if reset = '1' then
            yout <= (others => '0');
        elsif rising_edge(clk) then
            if enreg = '1' then
                yout <= regA(N+3 downto 4);
            end if;
        end if;
    end process;

    cnt   <= tc when tc <= 3 else 3;
    enacc <= '1' when (tc >= N and tc <= N+3) else '0';
    enreg <= '1' when tc = N+4 else '0';

    control : process (clk, reset)
    begin
        if reset = '1' then
            tc <= IDLE;
        elsif rising_edge(clk) then
            if strobe = '1' then
                tc <= 0;
            elsif tc < IDLE then
                tc <= tc + 1;
            end if;
        end if;
    end process;

end arch1;

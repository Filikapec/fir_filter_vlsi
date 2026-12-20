library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity fir_design_mfa_tb is
    generic (N : natural := 10);
end fir_design_mfa_tb;

architecture TB_ARCHITECTURE of fir_design_mfa_tb is
    signal clk    : std_logic := '0';
    signal reset  : std_logic := '0';
    signal xin    : std_logic_vector(N-1 downto 0) := (others => '0');
    signal strobe : std_logic := '0';
    signal yout   : std_logic_vector(N-1 downto 0);

    file INFILE : TEXT open READ_MODE is "ECG.txt";
    file OUTFILE : TEXT open WRITE_MODE is "yout_mfa.txt";
    constant precision : positive := 10;
    subtype int is integer range -2**(precision-1) to 2**(precision-1)-1;
    type array1 is array (0 to 249) of int;
    signal ECG    : array1 := (others => 0);
    signal ENDSIM : boolean := false;
    constant CLK_PERIOD : time := 100 ns;
begin
    UUT : entity work.fir_design_mfa
        generic map (N => N)
        port map (clk => clk, reset => reset, xin => xin, strobe => strobe, yout => yout);

    main : process is
        procedure read_ECG_data is
            variable IN_LINE : LINE;
            variable XIN_TEMP : int;
        begin
            for j in 0 to 249 loop
                readline(INFILE, IN_LINE);
                read(IN_LINE, XIN_TEMP);
                ECG(j) <= XIN_TEMP;
            end loop;
        end procedure;
        variable OUT_LINE : LINE;
    begin
        read_ECG_data;
        wait for 10 ns;
        reset <= '1';
        wait for CLK_PERIOD;
        reset <= '0';
        for k in 0 to 9 loop
            for j in 0 to 249 loop
                xin <= std_logic_vector(to_signed(ECG(j), N));
                wait for CLK_PERIOD;
                strobe <= '1';
                wait for CLK_PERIOD;
                strobe <= '0';
                wait for CLK_PERIOD*100;
                write(OUT_LINE, to_integer(signed(yout)));
                writeline(OUTFILE, OUT_LINE);
            end loop;
        end loop;
        ENDSIM <= true;
        wait;
    end process main;

    CLK_GEN : process
    begin
        if ENDSIM = false then
            clk <= '0'; wait for CLK_PERIOD/2;
            clk <= '1'; wait for CLK_PERIOD/2;
        else
            wait;
        end if;
    end process;
end TB_ARCHITECTURE;

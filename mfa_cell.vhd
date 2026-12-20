library ieee;
use ieee.std_logic_1164.all;

entity mfa_cell is
    port (
        clk, reset : in  std_logic;
        b    : in  std_logic;   -- B(i)(j)
        a    : in  std_logic;   -- A(i)(i)
        inv  : in  std_logic;
        zin  : in  std_logic;
        cin  : in  std_logic;
        zout : out std_logic;
        cout : out std_logic
    );
end mfa_cell;

architecture structural of mfa_cell is
    signal and_o, bb, z : std_logic;
begin
    and_o <= b and a;
    bb    <= and_o xor inv;

    FA : entity work.full_adder
        port map (a => zin, b => bb, cin => cin, sum => z, cout => cout, p => open);

    DFF : process (clk, reset)
    begin
        if reset = '1' then
            zout <= '0';
        elsif rising_edge(clk) then
            zout <= z;
        end if;
    end process;
end structural;

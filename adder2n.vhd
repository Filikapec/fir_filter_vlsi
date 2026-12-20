library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity adder2n is
    generic (N : natural := 10);
    port (
        a, b : in  std_logic_vector(N-1 downto 0);
        ci   : in  std_logic;
        z    : out std_logic_vector(N-1 downto 0);
        co   : out std_logic
    );
end adder2n;

architecture behavioral of adder2n is
    signal s : unsigned(N downto 0);
    signal c : unsigned(0 downto 0);
begin
    c(0) <= ci;
    s    <= ('0' & unsigned(a)) + ('0' & unsigned(b)) + resize(c, N+1);
    z    <= std_logic_vector(s(N-1 downto 0));
    co   <= s(N);
end behavioral;
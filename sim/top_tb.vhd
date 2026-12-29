-- Self-checking testbench of top.vhd (VHDL-2008).
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use STD.ENV.ALL;

entity top_tb is
end top_tb;

architecture sim of top_tb is
    constant WAIT_TIME : integer := 8;
    -- top uses the default STABILITY_COUNT of debounce (20000 cycles).
    constant DEBOUNCE_CYCLES : integer := 20010;
    signal clk    : std_logic := '0';
    signal btn_in : std_logic := '1';
    signal led    : std_logic_vector(5 downto 0);
begin
    clk <= not clk after 5 ns;

    dut: entity work.top
        generic map (WAIT_TIME => WAIT_TIME)
        port map (clk => clk, btn_in => btn_in, led => led);

    process
        variable last : std_logic_vector(5 downto 0);

        procedure expect_for(cycles : integer; value : std_logic_vector(5 downto 0); what : string) is
        begin
            for i in 1 to cycles loop
                wait until falling_edge(clk);
                assert led = value
                    report what & ": led is " & to_string(led) & ", expected " & to_string(value)
                    severity failure;
            end loop;
        end procedure;

        procedure wait_change(limit : integer; what : string) is
            variable first : std_logic_vector(5 downto 0);
            variable i     : integer := 0;
        begin
            first := led;
            while led = first loop
                assert i < limit report what & ": led did not change" severity failure;
                wait until falling_edge(clk);
                i := i + 1;
            end loop;
            assert led = std_logic_vector(unsigned(first) - 1)
                report what & ": led went from " & to_string(first) & " to " & to_string(led)
                severity failure;
        end procedure;
    begin
        expect_for(DEBOUNCE_CYCLES - 20, "111111", "LEDs off at the start");
        wait_change(20 + WAIT_TIME + 2, "first count");

        -- The LEDs are active low: the count goes down on the pins. 70 steps include the wrap.
        for i in 1 to 70 loop
            last := led;
            expect_for(WAIT_TIME, last, "between two counts");
            expect_for(1, std_logic_vector(unsigned(last) - 1), "count");
        end loop;

        btn_in <= '0';
        for i in 1 to DEBOUNCE_CYCLES loop
            wait until falling_edge(clk);
        end loop;
        last := led;
        expect_for(20 * WAIT_TIME, last, "button pressed");

        btn_in <= '1';
        wait_change(DEBOUNCE_CYCLES + WAIT_TIME + 2, "button released");
        report "PASS top_tb";
        finish;
    end process;
end sim;

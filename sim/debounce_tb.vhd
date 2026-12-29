-- Self-checking testbench of debounce.vhd (VHDL-2008).
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use STD.ENV.ALL;

entity debounce_tb is
end debounce_tb;

architecture sim of debounce_tb is
    constant STABILITY_COUNT : integer := 10;
    -- One cycle samples the input, STABILITY_COUNT cycles count, one cycle writes the output.
    constant LATENCY : integer := STABILITY_COUNT + 2;
    signal clk     : std_logic := '0';
    signal btn_in  : std_logic := '1';
    signal btn_out : std_logic;
begin
    clk <= not clk after 5 ns;

    dut: entity work.debounce
        generic map (STABILITY_COUNT => STABILITY_COUNT)
        port map (clk => clk, btn_in => btn_in, btn_out => btn_out);

    process
        procedure expect_for(cycles : integer; value : std_logic; what : string) is
        begin
            for i in 1 to cycles loop
                wait until falling_edge(clk);
                assert btn_out = value
                    report what & ": btn_out is " & to_string(btn_out) & ", expected " & to_string(value)
                    severity failure;
            end loop;
        end procedure;

        -- The output must keep the old value until the last cycle of the latency.
        procedure change_input(value : std_logic; what : string) is
        begin
            btn_in <= value;
            expect_for(LATENCY - 1, not value, what);
            expect_for(3 * LATENCY, value, what);
        end procedure;
    begin
        for i in 1 to 2 * LATENCY loop
            wait until falling_edge(clk);
        end loop;
        expect_for(1, '1', "released after the start");

        btn_in <= '0';
        expect_for(STABILITY_COUNT / 2, '1', "short pulse");
        btn_in <= '1';
        expect_for(3 * LATENCY, '1', "after the short pulse");

        for i in 1 to 20 loop
            btn_in <= not btn_in;
            expect_for(3, '1', "bounces");
        end loop;

        change_input('0', "press");
        change_input('1', "release");
        report "PASS debounce_tb";
        finish;
    end process;
end sim;

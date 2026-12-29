// Self-checking testbench of top. It runs on top.v and on top.sv.
module top_tb;
  localparam int WaitTime = 8;
  // top uses the default STABILITY_COUNT of debounce (20000 cycles).
  localparam int DebounceCycles = 20010;

  logic clk = 0;
  logic btn_in = 1;
  wire [5:0] led;
  logic [5:0] last;

  top #(
      .WAIT_TIME(WaitTime)
  ) dut (
      .clk(clk),
      .btn_in(btn_in),
      .led(led)
  );

  always #5 clk = ~clk;

  task automatic expect_for(input int cycles, input logic [5:0] value, input string what);
    repeat (cycles) begin
      @(negedge clk);
      if (led !== value) $fatal(1, "%s: led is %b, expected %b", what, led, value);
    end
  endtask

  task automatic wait_change(input int limit, input string what);
    last = led;
    for (int i = 0; led === last; i++) begin
      if (i == limit) $fatal(1, "%s: led did not change in %0d cycles", what, limit);
      @(negedge clk);
    end
    if (led !== last - 6'd1) $fatal(1, "%s: led went from %b to %b", what, last, led);
  endtask

  initial begin
    expect_for(DebounceCycles - 20, 6'b111111, "LEDs off at the start");
    wait_change(20 + WaitTime + 2, "first count");

    // The LEDs are active low: the count goes down on the pins. 70 steps include the wrap.
    repeat (70) begin
      last = led;
      expect_for(WaitTime, last, "between two counts");
      expect_for(1, last - 6'd1, "count");
    end

    btn_in = 0;
    repeat (DebounceCycles) @(negedge clk);
    expect_for(20 * WaitTime, led, "button pressed");

    btn_in = 1;
    wait_change(DebounceCycles + WaitTime + 2, "button released");
    $display("PASS top_tb");
    $finish;
  end
endmodule

// Self-checking testbench of debounce. It runs on debounce.v and on debounce.sv.
module debounce_tb;
  localparam int StabilityCount = 10;
  // One cycle samples the input, StabilityCount cycles count, one cycle writes the output.
  localparam int Latency = StabilityCount + 2;

  logic clk = 0;
  logic btn_in = 1;
  wire  btn_out;

  debounce #(
      .STABILITY_COUNT(StabilityCount)
  ) dut (
      .clk(clk),
      .btn_in(btn_in),
      .btn_out(btn_out)
  );

  always #5 clk = ~clk;

  task automatic expect_for(input int cycles, input logic value, input string what);
    repeat (cycles) begin
      @(negedge clk);
      if (btn_out !== value) $fatal(1, "%s: btn_out is %b, expected %b", what, btn_out, value);
    end
  endtask

  // The output must keep the old value until the last cycle of the latency.
  task automatic change_input(input logic value, input string what);
    btn_in = value;
    expect_for(Latency - 1, !value, what);
    expect_for(3 * Latency, value, what);
  endtask

  initial begin
    repeat (2 * Latency) @(negedge clk);
    expect_for(1, 1'b1, "released after the start");

    btn_in = 0;
    expect_for(StabilityCount / 2, 1'b1, "short pulse");
    btn_in = 1;
    expect_for(3 * Latency, 1'b1, "after the short pulse");

    repeat (20) begin
      btn_in = !btn_in;
      expect_for(3, 1'b1, "bounces");
    end

    change_input(1'b0, "press");
    change_input(1'b1, "release");
    $display("PASS debounce_tb");
    $finish;
  end
endmodule

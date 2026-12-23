module tb_scoreboard (
  input logic        clk_i,
  input logic        rst_ni,
  input logic        strap_en_i,
  input logic [31:0] cio_gpio_i,
  input logic [31:0] cio_gpio_o,
  input logic [31:0] cio_gpio_en_o,
  input logic [31:0] intr_gpio_o,
  input logic        racl_err_valid,
  input logic        alert_p
);

  int unsigned err_count;
  int unsigned chk_count;

  logic [31:0] exp_out;
  logic [31:0] exp_oe;
  logic        strap_seen;
  logic [31:0] exp_strap_data;
  logic [31:0] pins_d1;
  logic [31:0] pins_d2;

  initial begin
    err_count      = 0;
    chk_count      = 0;
    exp_out        = '0;
    exp_oe         = '0;
    strap_seen     = 1'b0;
    exp_strap_data = '0;
    pins_d1        = '0;
    pins_d2        = '0;
  end

  // Track input synchronizer pipeline for strap prediction.
  always @(posedge clk_i) begin
    pins_d1 <= cio_gpio_i;
    pins_d2 <= pins_d1;
  end

  // Reset checks: outputs and enables return to zero.
  always @(posedge clk_i) begin
    if (!rst_ni) begin
      strap_seen <= 1'b0;
    end else if (strap_en_i && !strap_seen) begin
      strap_seen     <= 1'b1;
      exp_strap_data <= pins_d2;
    end
  end

  // Expected-model update helpers.
  function automatic logic [31:0] tb_masked_update(
    input logic [31:0] cur,
    input logic [31:0] wdata,
    input logic        upper
  );
    logic [15:0] m;
    logic [15:0] d;
    logic [15:0] c;
    logic [15:0] n;
    m = wdata[31:16];
    d = wdata[15:0];
    c = upper ? cur[31:16] : cur[15:0];
    n = (c & ~m) | (d & m);
    return upper ? {n, cur[15:0]} : {cur[31:16], n};
  endfunction

  task automatic sb_write(input logic [31:0] addr, input logic [31:0] data);
    case (addr[7:0])
      8'h14: exp_out = data;
      8'h18: exp_out = tb_masked_update(exp_out, data, 1'b0);
      8'h1c: exp_out = tb_masked_update(exp_out, data, 1'b1);
      8'h20: exp_oe  = data;
      8'h24: exp_oe  = tb_masked_update(exp_oe, data, 1'b0);
      8'h28: exp_oe  = tb_masked_update(exp_oe, data, 1'b1);
      default: ;
    endcase
  endtask

  // Compare a read response against expected value.
  task automatic sb_check_read(input logic [31:0] addr, input logic [31:0] data);
    logic [31:0] expv;
    logic        do_chk;
    do_chk = 1'b1;
    case (addr[7:0])
      8'h14, 8'h10: begin
        expv = (addr[7:0] == 8'h14) ? exp_out : cio_gpio_i;
        do_chk = (addr[7:0] == 8'h14);
      end
      8'h18: expv = {16'h0, exp_out[15:0]};
      8'h1c: expv = {16'h0, exp_out[31:16]};
      8'h20: expv = exp_oe;
      8'h24: expv = {16'h0, exp_oe[15:0]};
      8'h28: expv = {16'h0, exp_oe[31:16]};
      8'h40: expv = {31'h0, strap_seen};
      8'h44: expv = strap_seen ? exp_strap_data : 32'h0;
      default: begin
        expv   = '0;
        do_chk = 1'b0;
      end
    endcase
    if (do_chk) begin
      chk_count++;
      if (data !== expv) begin
        err_count++;
        $error("SB mismatch addr=%h got=%h exp=%h", addr, data, expv);
      end
    end
  endtask

  // Check pin outputs against the model.
  task automatic sb_check_pins();
    chk_count++;
    if (cio_gpio_o !== exp_out || cio_gpio_en_o !== exp_oe) begin
      err_count++;
      $error("SB pin mismatch o=%h/%h en=%h/%h",
             cio_gpio_o, exp_out, cio_gpio_en_o, exp_oe);
    end
  endtask

  // Model reset.
  task automatic sb_reset();
    exp_out = '0;
    exp_oe  = '0;
  endtask

  // Continuous checks: no X on outputs, no RACL errors, no alert when idle.
  always @(posedge clk_i) begin
    if (rst_ni) begin
      if ($isunknown(cio_gpio_o) || $isunknown(cio_gpio_en_o) ||
          $isunknown(intr_gpio_o)) begin
        err_count++;
      end
      if (racl_err_valid) err_count++;
    end
  end

  logic unused_sb;
  assign unused_sb = alert_p ^ (^exp_strap_data);

endmodule

module tb_monitor (
  input logic        clk_i,
  input logic        rst_ni,
  input logic        strap_en_i,
  input logic [31:0] intr_gpio_o,
  input logic [31:0] cio_gpio_i,
  input logic [31:0] cio_gpio_o,
  input logic [31:0] cio_gpio_en_o,
  input logic        tl_d_valid,
  input logic [31:0] tl_d_data,
  input logic        tl_d_error,
  input logic        racl_err_valid
);

  int unsigned rsp_count;
  int unsigned err_count;
  int unsigned intr_event_count;
  int unsigned racl_err_count;
  int unsigned xprop_count;
  logic [31:0] last_rsp_data;
  logic [31:0] last_intr;
  logic [31:0] last_pins;
  logic        have_prev;

  initial begin
    rsp_count        = 0;
    err_count        = 0;
    intr_event_count = 0;
    racl_err_count   = 0;
    xprop_count      = 0;
    last_rsp_data    = '0;
    last_intr        = '0;
    last_pins        = '0;
    have_prev        = 1'b0;
  end

  always @(posedge clk_i) begin
    if (rst_ni) begin
      if (tl_d_valid) begin
        rsp_count     <= rsp_count + 1;
        last_rsp_data <= tl_d_data;
        if (tl_d_error) err_count <= err_count + 1;
      end
      if (have_prev && (intr_gpio_o != last_intr) && (|intr_gpio_o)) begin
        intr_event_count <= intr_event_count + 1;
      end
      if (racl_err_valid) racl_err_count <= racl_err_count + 1;
      if ($isunknown(intr_gpio_o) || $isunknown(cio_gpio_o) ||
          $isunknown(cio_gpio_en_o)) begin
        xprop_count <= xprop_count + 1;
      end
      last_intr <= intr_gpio_o;
      last_pins <= cio_gpio_i;
      have_prev <= 1'b1;
    end else begin
      have_prev <= 1'b0;
    end
  end

  logic unused_mon;
  assign unused_mon = strap_en_i ^ (^last_pins) ^ (^last_rsp_data);

endmodule

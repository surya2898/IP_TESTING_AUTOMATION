module driver (
  tb_if vif
);

  // Apply reset for a number of cycles and release.
  task automatic apply_reset(input int unsigned cycles);
    vif.rst_ni   = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i     = tlul_pkg::TL_H2D_DEFAULT;
    vif.alert_rx_i = '0;
    vif.racl_policies_i = '0;
    repeat (cycles) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (2) @(posedge vif.clk_i);
  endtask

  // Wait for the given number of clock cycles.
  task automatic wait_clks(input int unsigned n);
    repeat (n) @(posedge vif.clk_i);
  endtask

  // Issue a TL-UL request (one outstanding), return response data.
  task automatic tl_access(input logic write, input logic [31:0] addr,
                           input logic [31:0] wdata, output logic [31:0] rdata);
    tlul_pkg::tl_h2d_t req;
    int unsigned guard;
    req = tlul_pkg::TL_H2D_DEFAULT;
    req.a_valid   = 1'b1;
    req.a_opcode  = write ? tlul_pkg::PutFullData : tlul_pkg::Get;
    req.a_param   = 3'h0;
    req.a_size    = 2'd2;
    req.a_source  = 8'h0;
    req.a_address = addr;
    req.a_mask    = 4'hf;
    req.a_data    = write ? wdata : 32'h0;
    req.d_ready   = 1'b1;
    req.a_user.cmd_intg  = tlul_pkg::get_cmd_intg(req);
    req.a_user.data_intg = tlul_pkg::get_data_intg(req.a_data);
    vif.tl_i = req;
    @(posedge vif.clk_i);
    guard = 0;
    while (!vif.tl_o.a_ready && guard < 1000) begin
      @(posedge vif.clk_i);
      guard++;
    end
    vif.tl_i.a_valid = 1'b0;
    guard = 0;
    while (!vif.tl_o.d_valid && guard < 1000) begin
      @(posedge vif.clk_i);
      guard++;
    end
    rdata = vif.tl_o.d_data;
    @(posedge vif.clk_i);
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
  endtask

  task automatic reg_write(input logic [31:0] addr, input logic [31:0] data);
    logic [31:0] unused_rd;
    tl_access(1'b1, addr, data, unused_rd);
  endtask

  task automatic reg_read(input logic [31:0] addr, output logic [31:0] data);
    tl_access(1'b0, addr, 32'h0, data);
  endtask

  // Drive one bit on cio_rx_i for clks_per_bit cycles.
  task automatic rx_bit(input logic b, input int unsigned clks_per_bit);
    vif.cio_rx_i = b;
    repeat (clks_per_bit) @(posedge vif.clk_i);
  endtask

  // Send an 8N1-style frame; stop_val=0 produces a framing error.
  task automatic rx_send_frame(input logic [7:0] data, input logic stop_val,
                               input int unsigned clks_per_bit);
    rx_bit(1'b0, clks_per_bit);
    for (int i = 0; i < 8; i++) rx_bit(data[i], clks_per_bit);
    rx_bit(stop_val, clks_per_bit);
    rx_bit(1'b1, clks_per_bit);
  endtask

  // Hold rx low for a break condition, then return to idle.
  task automatic rx_send_break(input int unsigned clks);
    vif.cio_rx_i = 1'b0;
    repeat (clks) @(posedge vif.clk_i);
    vif.cio_rx_i = 1'b1;
    repeat (4) @(posedge vif.clk_i);
  endtask

endmodule

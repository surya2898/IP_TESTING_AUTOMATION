module test_cases_part_09 (
  tb_if vif
);

  logic        t_fail;
  string       t_reason;

  task automatic tl_access(input logic write, input logic [31:0] addr,
                           input logic [31:0] wdata, output logic [31:0] rdata,
                           output logic err);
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
    err   = vif.tl_o.d_error;
    @(posedge vif.clk_i);
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
  endtask

  task automatic do_reset();
    vif.rst_ni = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
    vif.alert_rx_i = '0;
    vif.racl_policies_i = '0;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);
  endtask

  // Write value to CTRL, read back and compare under reset mask.
  task automatic ctrl_wr_chk(input logic [31:0] value, input string tag);
    logic [31:0] rd, dummy;
    logic e1, e2;
    tl_access(1'b1, tb_pkg::UART_CTRL_OFFSET, value, dummy, e1);
    tl_access(1'b0, tb_pkg::UART_CTRL_OFFSET, 32'h0, rd, e2);
    if (e1 || e2) begin
      t_fail = 1'b1;
      t_reason = {"bus_error_", tag};
    end
    if ((rd & tb_pkg::UART_CTRL_RESET_MASK) !== (value & tb_pkg::UART_CTRL_RESET_MASK)) begin
      t_fail = 1'b1;
      t_reason = {"readback_mismatch_", tag};
      $display("CTRL %s wrote=%08h read=%08h", tag, value, rd);
    end
    if ((rd & ~tb_pkg::UART_CTRL_RESET_MASK) !== 32'h0) begin
      t_fail = 1'b1;
      t_reason = {"reserved_nonzero_", tag};
    end
  endtask

  task automatic test_009_intent_ai_register_ctrl_basic();
    logic [31:0] rd;
    logic e;
    logic [31:0] nco_vals [4];
    t_fail = 1'b0;
    t_reason = "none";
    do_reset();

    // Reset value
    tl_access(1'b0, tb_pkg::UART_CTRL_OFFSET, 32'h0, rd, e);
    if (rd !== tb_pkg::UART_CTRL_RESET_DEFAULT) begin
      t_fail = 1'b1;
      t_reason = "ctrl_reset_value";
    end

    ctrl_wr_chk(32'h0, "clear");
    // Single-bit fields: set then clear
    ctrl_wr_chk(32'h1, "tx_1");
    ctrl_wr_chk(32'h0, "tx_0");
    ctrl_wr_chk(32'h2, "rx_1");
    ctrl_wr_chk(32'h0, "rx_0");
    ctrl_wr_chk(32'h4, "nf_1");
    ctrl_wr_chk(32'h0, "nf_0");
    ctrl_wr_chk(32'h10, "slpbk_1");
    ctrl_wr_chk(32'h0, "slpbk_0");
    ctrl_wr_chk(32'h20, "llpbk_1");
    ctrl_wr_chk(32'h0, "llpbk_0");
    ctrl_wr_chk(32'h40, "pen_1");
    ctrl_wr_chk(32'h0, "pen_0");
    ctrl_wr_chk(32'h80, "podd_1");
    ctrl_wr_chk(32'h0, "podd_0");
    // RX break level enumerations
    for (int i = 0; i < 4; i++) begin
      ctrl_wr_chk(32'(i) << 8, "rxblvl");
    end
    ctrl_wr_chk(32'h0, "rxblvl_clr");
    // NCO values
    nco_vals[0] = 32'h0001_0000;
    nco_vals[1] = 32'h8000_0000;
    nco_vals[2] = 32'hFFFF_0000;
    nco_vals[3] = 32'h1234_0000;
    for (int i = 0; i < 4; i++) begin
      ctrl_wr_chk(nco_vals[i], "nco");
    end
    // Combined
    ctrl_wr_chk(32'h0042_03F7 & ~32'h30, "combined");
    ctrl_wr_chk(32'hFFFF_03F7 & ~32'h30, "all_fields");
    ctrl_wr_chk(32'h0, "final_clear");

    // Reserved bits written as ones must not stick
    begin
      logic [31:0] dummy;
      logic e1;
      tl_access(1'b1, tb_pkg::UART_CTRL_OFFSET, 32'h0000_FC08, dummy, e1);
      tl_access(1'b0, tb_pkg::UART_CTRL_OFFSET, 32'h0, rd, e);
      if ((rd & 32'h0000_FC08) !== 32'h0) begin
        t_fail = 1'b1;
        t_reason = "reserved_bits_writable";
      end
    end
    ctrl_wr_chk(32'h0, "restore");
  endtask

  task automatic report(input string name);
    if (t_fail) $display("TEST_RESULT: %s FAIL reason=%s", name, t_reason);
    else        $display("TEST_RESULT: %s PASS", name);
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_009_intent_ai_register_ctrl_basic();
    report("test_009_intent_ai_register_ctrl_basic");
    if (t_fail) fail_count++;
    else        pass_count++;
  endtask

endmodule

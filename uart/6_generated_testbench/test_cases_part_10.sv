module test_cases_part_10 (
  tb_if vif
);

  localparam logic [31:0] OVRD_ADDR = 32'h28;

  task automatic tl_xfer(input logic write, input logic [31:0] addr,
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
    err   = vif.tl_o.d_error || (guard >= 1000);
    @(posedge vif.clk_i);
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
  endtask

  task automatic do_reset();
    vif.rst_ni   = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i     = tlul_pkg::TL_H2D_DEFAULT;
    vif.alert_rx_i = '0;
    vif.racl_policies_i = '0;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);
  endtask

  task automatic test_010_intent_ai_register_ovrd_basic(output bit ok, output string reason);
    logic [31:0] rd;
    logic        err;
    logic [31:0] dummy;
    ok = 1'b1;
    reason = "";
    do_reset();

    // Reset default readback
    tl_xfer(1'b0, OVRD_ADDR, 32'h0, rd, err);
    if (err) begin ok = 1'b0; reason = "bus_error_initial_read"; end
    else if (rd !== 32'h0) begin ok = 1'b0; reason = "reset_default_mismatch"; end

    // Write Txen=0
    tl_xfer(1'b1, OVRD_ADDR, 32'h0, dummy, err);
    if (err && ok) begin ok = 1'b0; reason = "bus_error_write0"; end
    tl_xfer(1'b0, OVRD_ADDR, 32'h0, rd, err);
    if (ok && rd !== 32'h0) begin ok = 1'b0; reason = "readback_txen0_mismatch"; end

    // Txen=1, Txval=0
    tl_xfer(1'b1, OVRD_ADDR, 32'h1, dummy, err);
    if (err && ok) begin ok = 1'b0; reason = "bus_error_write1"; end
    tl_xfer(1'b0, OVRD_ADDR, 32'h0, rd, err);
    if (ok && rd !== 32'h1) begin ok = 1'b0; reason = "readback_txen1_txval0_mismatch"; end
    repeat (4) @(posedge vif.clk_i);
    if (ok && vif.cio_tx_o !== 1'b0) begin ok = 1'b0; reason = "tx_not_low_with_override"; end
    if (ok && vif.cio_tx_en_o !== 1'b1) begin ok = 1'b0; reason = "tx_en_not_set"; end

    // Txen=1, Txval=1
    tl_xfer(1'b1, OVRD_ADDR, 32'h3, dummy, err);
    if (err && ok) begin ok = 1'b0; reason = "bus_error_write3"; end
    tl_xfer(1'b0, OVRD_ADDR, 32'h0, rd, err);
    if (ok && rd !== 32'h3) begin ok = 1'b0; reason = "readback_txen1_txval1_mismatch"; end
    repeat (4) @(posedge vif.clk_i);
    if (ok && vif.cio_tx_o !== 1'b1) begin ok = 1'b0; reason = "tx_not_high_with_override"; end

    // Reserved bits must not be writable
    tl_xfer(1'b1, OVRD_ADDR, 32'hFFFFFFFF, dummy, err);
    tl_xfer(1'b0, OVRD_ADDR, 32'h0, rd, err);
    if (ok && rd !== 32'h3) begin ok = 1'b0; reason = "reserved_bits_modified"; end

    // Txval=0 with override via txval-only toggle
    tl_xfer(1'b1, OVRD_ADDR, 32'h1, dummy, err);
    repeat (4) @(posedge vif.clk_i);
    if (ok && vif.cio_tx_o !== 1'b0) begin ok = 1'b0; reason = "tx_not_low_after_toggle"; end

    // Disable override restores idle-high TX
    tl_xfer(1'b1, OVRD_ADDR, 32'h0, dummy, err);
    repeat (4) @(posedge vif.clk_i);
    if (ok && vif.cio_tx_o !== 1'b1) begin ok = 1'b0; reason = "tx_not_idle_after_disable"; end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    bit ok;
    string reason;
    test_010_intent_ai_register_ovrd_basic(ok, reason);
    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_010_intent_ai_register_ovrd_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_010_intent_ai_register_ovrd_basic FAIL reason=%s", reason);
    end
  endtask

endmodule

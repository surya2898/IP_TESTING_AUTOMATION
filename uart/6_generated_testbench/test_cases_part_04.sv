module test_cases_part_04 (
  tb_if vif
);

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

  task automatic wr(input logic [31:0] addr, input logic [31:0] data);
    logic [31:0] unused_rd;
    tl_access(1'b1, addr, data, unused_rd);
  endtask

  task automatic rd(input logic [31:0] addr, output logic [31:0] data);
    tl_access(1'b0, addr, 32'h0, data);
  endtask

  task automatic send_frame(input logic [7:0] data, input int unsigned cpb);
    vif.cio_rx_i = 1'b0;
    repeat (cpb) @(posedge vif.clk_i);
    for (int i = 0; i < 8; i++) begin
      vif.cio_rx_i = data[i];
      repeat (cpb) @(posedge vif.clk_i);
    end
    vif.cio_rx_i = 1'b1;
    repeat (2 * cpb) @(posedge vif.clk_i);
  endtask

  task automatic test_004_intent_ai_interrupt_rx_overflow_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rdat;
    logic        ok;
    string       reason;
    logic        seen_ovf;
    logic        bad_intr;
    logic [8:0]  cur;
    logic [8:0]  allowed;
    int unsigned n;
    ok       = 1'b1;
    reason   = "";
    seen_ovf = 1'b0;
    bad_intr = 1'b0;
    allowed  = 9'h14B;

    // Reset
    vif.rst_ni     = 1'b0;
    vif.cio_rx_i   = 1'b1;
    vif.tl_i       = tlul_pkg::TL_H2D_DEFAULT;
    vif.alert_rx_i = '0;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);

    // Configure: fast baud, RX enable, overflow interrupt enable
    wr(tb_pkg::UART_INTR_ENABLE_OFFSET, 32'h1 << tb_pkg::INTR_RX_OVERFLOW);
    wr(tb_pkg::UART_CTRL_OFFSET, 32'hFFFF0000 | tb_pkg::CTRL_RX_EN);
    rd(tb_pkg::UART_CTRL_OFFSET, rdat);
    if ((rdat & 32'hFFFF0002) !== 32'hFFFF0002) begin
      ok = 1'b0;
      reason = "ctrl_readback";
    end
    if (vif.intr_rx_overflow_o !== 1'b0) begin
      ok = 1'b0;
      reason = "overflow_early";
    end

    // Send more frames than the RX FIFO depth (64)
    n = 0;
    while (n < 70 && !seen_ovf) begin
      send_frame(8'(n), 16);
      n++;
      if (vif.intr_rx_overflow_o === 1'b1) seen_ovf = 1'b1;
      cur = {vif.intr_tx_empty_o, vif.intr_rx_parity_err_o, vif.intr_rx_timeout_o,
             vif.intr_rx_break_err_o, vif.intr_rx_frame_err_o, vif.intr_rx_overflow_o,
             vif.intr_tx_done_o, vif.intr_rx_watermark_o, vif.intr_tx_watermark_o};
      if ((cur & ~allowed) !== 9'h0) bad_intr = 1'b1;
    end
    // Send a few more to guarantee overflow
    if (!seen_ovf) begin
      repeat (3) send_frame(8'hA5, 16);
      repeat (4) @(posedge vif.clk_i);
      if (vif.intr_rx_overflow_o === 1'b1) seen_ovf = 1'b1;
    end

    if (!seen_ovf) begin
      ok = 1'b0;
      reason = "no_overflow_intr";
    end
    if (bad_intr) begin
      ok = 1'b0;
      reason = "unexpected_intr";
    end

    // STATUS: RXFULL (bit1) should be set
    rd(tb_pkg::UART_STATUS_OFFSET, rdat);
    if (rdat[1] !== 1'b1) begin
      ok = 1'b0;
      reason = "status_rxfull";
    end

    // INTR_STATE bit set
    rd(tb_pkg::UART_INTR_STATE_OFFSET, rdat);
    if (rdat[tb_pkg::INTR_RX_OVERFLOW] !== 1'b1) begin
      ok = 1'b0;
      reason = "intr_state_ovf";
    end
    if (rdat[tb_pkg::INTR_RX_FRAME_ERR] !== 1'b0 || rdat[tb_pkg::INTR_RX_PARITY_ERR] !== 1'b0) begin
      ok = 1'b0;
      reason = "unexpected_err_state";
    end

    // Clear and verify deassert
    wr(tb_pkg::UART_INTR_STATE_OFFSET, 32'h1 << tb_pkg::INTR_RX_OVERFLOW);
    repeat (4) @(posedge vif.clk_i);
    if (vif.intr_rx_overflow_o !== 1'b0) begin
      ok = 1'b0;
      reason = "ovf_not_cleared";
    end

    vif.cio_rx_i = 1'b1;
    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_004_intent_ai_interrupt_rx_overflow_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_004_intent_ai_interrupt_rx_overflow_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_004_intent_ai_interrupt_rx_overflow_basic(pass_count, fail_count);
  endtask

endmodule

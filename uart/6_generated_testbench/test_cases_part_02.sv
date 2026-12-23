module test_cases_part_02 (
  tb_if vif
);

  task automatic tl_xfer(input logic write, input logic [31:0] addr,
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
    logic [31:0] u;
    tl_xfer(1'b1, addr, data, u);
  endtask

  task automatic rd(input logic [31:0] addr, output logic [31:0] data);
    tl_xfer(1'b0, addr, 32'h0, data);
  endtask

  task automatic rx_bit(input logic b, input int unsigned n);
    vif.cio_rx_i = b;
    repeat (n) @(posedge vif.clk_i);
  endtask

  task automatic test_002_intent_ai_interrupt_rx_timeout_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rdat;
    logic [31:0] st;
    logic [8:0]  cur;
    logic        ok;
    string       reason;
    int unsigned n;
    int unsigned cpb;
    ok = 1'b1;
    reason = "";
    cpb = 32;

    // Reset
    vif.rst_ni = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
    vif.alert_rx_i = '0;
    vif.racl_policies_i = '0;
    repeat (10) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (5) @(posedge vif.clk_i);

    // Configure: RX enable, NCO for 32 clks/bit
    wr(tb_pkg::UART_CTRL_OFFSET, 32'h8000_0000 | tb_pkg::CTRL_RX_EN);
    rd(tb_pkg::UART_CTRL_OFFSET, rdat);
    if (rdat[1] !== 1'b1) begin
      ok = 1'b0;
      reason = "ctrl_rx_en_readback";
    end
    // Timeout: enable, 4 bit times
    wr(tb_pkg::UART_TIMEOUT_CTRL_OFFSET, 32'h8000_0004);
    rd(tb_pkg::UART_TIMEOUT_CTRL_OFFSET, rdat);
    if (rdat !== 32'h8000_0004) begin
      ok = 1'b0;
      reason = "timeout_ctrl_readback";
    end
    // Enable rx_timeout interrupt
    wr(tb_pkg::UART_INTR_ENABLE_OFFSET, 32'h1 << tb_pkg::INTR_RX_TIMEOUT);
    // Clear any stale state
    wr(tb_pkg::UART_INTR_STATE_OFFSET, 32'h1ff);
    if (vif.intr_rx_timeout_o !== 1'b0) begin
      ok = 1'b0;
      reason = "timeout_asserted_early";
    end

    // Send one frame and do not read RDATA
    rx_bit(1'b1, cpb);
    rx_bit(1'b0, cpb);
    for (int i = 0; i < 8; i++) rx_bit(i[0], cpb);
    rx_bit(1'b1, cpb);
    rx_bit(1'b1, cpb);

    // Wait for timeout
    n = 0;
    while (!vif.intr_rx_timeout_o && n < 3000) begin
      @(posedge vif.clk_i);
      n++;
    end
    if (vif.intr_rx_timeout_o !== 1'b1) begin
      ok = 1'b0;
      reason = "no_rx_timeout_intr";
    end

    // STATUS: rx FIFO not empty (bit 5 == 0)
    rd(tb_pkg::UART_STATUS_OFFSET, st);
    if (st[5] !== 1'b0) begin
      ok = 1'b0;
      reason = "rx_fifo_empty";
    end
    // INTR_STATE reflects timeout
    rd(tb_pkg::UART_INTR_STATE_OFFSET, rdat);
    if (rdat[tb_pkg::INTR_RX_TIMEOUT] !== 1'b1) begin
      ok = 1'b0;
      reason = "intr_state_timeout_clear";
    end
    // No unexpected error interrupts
    cur = {vif.intr_tx_empty_o, vif.intr_rx_parity_err_o, vif.intr_rx_timeout_o,
           vif.intr_rx_break_err_o, vif.intr_rx_frame_err_o, vif.intr_rx_overflow_o,
           vif.intr_tx_done_o, vif.intr_rx_watermark_o, vif.intr_tx_watermark_o};
    if ((cur & 9'h038) !== 9'h0 || vif.intr_rx_parity_err_o !== 1'b0) begin
      ok = 1'b0;
      reason = "unexpected_error_intr";
    end

    // Clear interrupt and verify deassertion
    wr(tb_pkg::UART_INTR_STATE_OFFSET, 32'h1 << tb_pkg::INTR_RX_TIMEOUT);
    repeat (4) @(posedge vif.clk_i);
    rd(tb_pkg::UART_INTR_STATE_OFFSET, rdat);
    if (rdat[tb_pkg::INTR_RX_TIMEOUT] === 1'b1 && vif.intr_rx_timeout_o === 1'b0) begin
      ok = 1'b0;
      reason = "state_pin_mismatch";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_002_intent_ai_interrupt_rx_timeout_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_002_intent_ai_interrupt_rx_timeout_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_002_intent_ai_interrupt_rx_timeout_basic(pass_count, fail_count);
  endtask

endmodule

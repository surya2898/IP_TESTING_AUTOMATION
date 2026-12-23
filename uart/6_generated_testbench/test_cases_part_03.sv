module test_cases_part_03 (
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

  task automatic rx_bit(input logic b, input int unsigned n);
    vif.cio_rx_i = b;
    repeat (n) @(posedge vif.clk_i);
  endtask

  task automatic test_003_intent_ai_interrupt_rx_frame_err_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd;
    logic [7:0]  data;
    string       reason;
    bit          ok;
    int unsigned n;
    int unsigned cpb;
    logic [8:0]  cur;

    ok     = 1'b1;
    reason = "";
    cpb    = 32;
    data   = 8'h55;

    // Reset
    vif.rst_ni   = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i     = tlul_pkg::TL_H2D_DEFAULT;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);

    // Configure: RX enable, NCO=0x8000 (32 clks/bit), enable frame_err interrupt
    tl_access(1'b1, tb_pkg::UART_CTRL_OFFSET, 32'h8000_0002, rd);
    tl_access(1'b1, tb_pkg::UART_INTR_ENABLE_OFFSET, 32'h1 << tb_pkg::INTR_RX_FRAME_ERR, rd);
    tl_access(1'b0, tb_pkg::UART_CTRL_OFFSET, 32'h0, rd);
    if ((rd & 32'hffff0002) !== 32'h8000_0002) begin
      ok = 1'b0;
      reason = "ctrl_readback";
    end
    if (vif.intr_rx_frame_err_o !== 1'b0) begin
      ok = 1'b0;
      reason = "frame_err_early";
    end

    // Frame without valid stop bit
    rx_bit(1'b1, cpb);
    rx_bit(1'b0, cpb);
    for (int i = 0; i < 8; i++) rx_bit(data[i], cpb);
    rx_bit(1'b0, cpb);
    vif.cio_rx_i = 1'b1;

    n = 0;
    while (!vif.intr_rx_frame_err_o && n < 2000) begin
      @(posedge vif.clk_i);
      n++;
    end
    if (vif.intr_rx_frame_err_o !== 1'b1) begin
      ok = 1'b0;
      reason = "no_frame_err_intr";
    end

    // INTR_STATE should show frame error
    tl_access(1'b0, tb_pkg::UART_INTR_STATE_OFFSET, 32'h0, rd);
    if (rd[tb_pkg::INTR_RX_FRAME_ERR] !== 1'b1) begin
      ok = 1'b0;
      reason = "intr_state_bit";
    end

    // No unexpected interrupts
    cur = {vif.intr_tx_empty_o, vif.intr_rx_parity_err_o, vif.intr_rx_timeout_o,
           vif.intr_rx_break_err_o, vif.intr_rx_frame_err_o, vif.intr_rx_overflow_o,
           vif.intr_tx_done_o, vif.intr_rx_watermark_o, vif.intr_tx_watermark_o};
    if ((cur & ~9'h012) !== 9'h0) begin
      ok = 1'b0;
      reason = "unexpected_intr";
    end
    if (vif.tl_o.d_error !== 1'b0) begin
      ok = 1'b0;
      reason = "tl_error";
    end

    // Clear and verify deassertion
    tl_access(1'b1, tb_pkg::UART_INTR_STATE_OFFSET, 32'h1 << tb_pkg::INTR_RX_FRAME_ERR, rd);
    repeat (4) @(posedge vif.clk_i);
    if (vif.intr_rx_frame_err_o !== 1'b0) begin
      ok = 1'b0;
      reason = "intr_not_cleared";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_003_intent_ai_interrupt_rx_frame_err_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_003_intent_ai_interrupt_rx_frame_err_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_003_intent_ai_interrupt_rx_frame_err_basic(pass_count, fail_count);
  endtask

endmodule

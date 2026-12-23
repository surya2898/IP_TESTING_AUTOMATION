module test_cases_part_06 (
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
    logic [31:0] u;
    tl_access(1'b1, addr, data, u);
  endtask

  task automatic rd(input logic [31:0] addr, output logic [31:0] data);
    tl_access(1'b0, addr, 32'h0, data);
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

  task automatic send_frame(input logic [7:0] d);
    vif.cio_rx_i = 1'b0;
    repeat (16) @(posedge vif.clk_i);
    for (int i = 0; i < 8; i++) begin
      vif.cio_rx_i = d[i];
      repeat (16) @(posedge vif.clk_i);
    end
    vif.cio_rx_i = 1'b1;
    repeat (32) @(posedge vif.clk_i);
  endtask

  task automatic test_006_intent_ai_register_fifo_ctrl_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rdv;
    logic [31:0] expv;
    string reason;
    bit failed;
    failed = 1'b0;
    reason = "";
    do_reset();

    // RX interrupt level sweep
    for (int r = 0; r <= 6; r++) begin
      expv = 32'(r) << 2;
      wr(tb_pkg::UART_FIFO_CTRL_OFFSET, expv);
      rd(tb_pkg::UART_FIFO_CTRL_OFFSET, rdv);
      if (rdv !== expv && !failed) begin
        failed = 1'b1;
        reason = "rxilvl_readback_mismatch";
      end
    end
    // TX interrupt level sweep
    for (int t = 0; t <= 4; t++) begin
      expv = 32'(t) << 5;
      wr(tb_pkg::UART_FIFO_CTRL_OFFSET, expv);
      rd(tb_pkg::UART_FIFO_CTRL_OFFSET, rdv);
      if (rdv !== expv && !failed) begin
        failed = 1'b1;
        reason = "txilvl_readback_mismatch";
      end
    end
    // Reset bits read back as 0
    wr(tb_pkg::UART_FIFO_CTRL_OFFSET, 32'h1);
    rd(tb_pkg::UART_FIFO_CTRL_OFFSET, rdv);
    if (rdv[0] !== 1'b0 && !failed) begin
      failed = 1'b1;
      reason = "rxrst_not_zero";
    end
    wr(tb_pkg::UART_FIFO_CTRL_OFFSET, 32'h2);
    rd(tb_pkg::UART_FIFO_CTRL_OFFSET, rdv);
    if (rdv[1] !== 1'b0 && !failed) begin
      failed = 1'b1;
      reason = "txrst_not_zero";
    end

    // TX watermark: TX FIFO empty (< level) so state bit set
    wr(tb_pkg::UART_FIFO_CTRL_OFFSET, 32'h0);
    rd(tb_pkg::UART_INTR_STATE_OFFSET, rdv);
    if (rdv[tb_pkg::INTR_TX_WATERMARK] !== 1'b1 && !failed) begin
      failed = 1'b1;
      reason = "tx_watermark_state_not_set";
    end

    // RX watermark with level 2 chars (Rxilvl=1)
    wr(tb_pkg::UART_INTR_ENABLE_OFFSET, 32'h1ff);
    wr(tb_pkg::UART_CTRL_OFFSET, 32'hffff0000 | tb_pkg::CTRL_RX_EN);
    wr(tb_pkg::UART_FIFO_CTRL_OFFSET, 32'h1 << 2);
    send_frame(8'hA5);
    rd(tb_pkg::UART_INTR_STATE_OFFSET, rdv);
    if (rdv[tb_pkg::INTR_RX_WATERMARK] !== 1'b0 && !failed) begin
      failed = 1'b1;
      reason = "rx_watermark_early";
    end
    if (vif.intr_rx_watermark_o !== 1'b0 && !failed) begin
      failed = 1'b1;
      reason = "rx_watermark_pin_early";
    end
    send_frame(8'h5A);
    rd(tb_pkg::UART_INTR_STATE_OFFSET, rdv);
    if (rdv[tb_pkg::INTR_RX_WATERMARK] !== 1'b1 && !failed) begin
      failed = 1'b1;
      reason = "rx_watermark_state_missing";
    end
    if (vif.intr_rx_watermark_o !== 1'b1 && !failed) begin
      failed = 1'b1;
      reason = "rx_watermark_pin_missing";
    end
    // Reset RX FIFO deasserts watermark
    wr(tb_pkg::UART_FIFO_CTRL_OFFSET, (32'h1 << 2) | 32'h1);
    repeat (4) @(posedge vif.clk_i);
    if (vif.intr_rx_watermark_o !== 1'b0 && !failed) begin
      failed = 1'b1;
      reason = "rx_watermark_not_cleared_by_rst";
    end
    if (vif.intr_rx_overflow_o !== 1'b0 && !failed) begin
      failed = 1'b1;
      reason = "unexpected_overflow";
    end

    if (failed) begin
      fail_count++;
      $display("TEST_RESULT: test_006_intent_ai_register_fifo_ctrl_basic FAIL reason=%s", reason);
    end else begin
      pass_count++;
      $display("TEST_RESULT: test_006_intent_ai_register_fifo_ctrl_basic PASS");
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_006_intent_ai_register_fifo_ctrl_basic(pass_count, fail_count);
  endtask

endmodule

module test_cases_part_05 (
  tb_if vif
);

  task automatic apply_rst();
    vif.rst_ni          = 1'b0;
    vif.cio_rx_i        = 1'b1;
    vif.tl_i            = tlul_pkg::TL_H2D_DEFAULT;
    vif.alert_rx_i      = '0;
    vif.racl_policies_i = '0;
    repeat (8) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (4) @(posedge vif.clk_i);
  endtask

  task automatic tl_acc(input logic write, input logic [31:0] addr,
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
    tl_acc(1'b1, addr, data, u);
  endtask

  task automatic rd(input logic [31:0] addr, output logic [31:0] data);
    tl_acc(1'b0, addr, 32'h0, data);
  endtask

  task automatic rxb(input logic b, input int unsigned n);
    vif.cio_rx_i = b;
    repeat (n) @(posedge vif.clk_i);
  endtask

  task automatic test_005_intent_ai_interrupt_rx_parity_err_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rdv;
    logic [7:0]  data;
    logic        bad_par;
    logic [8:0]  cur;
    string       reason;
    bit          ok;
    int unsigned n;
    ok     = 1'b1;
    reason = "";
    data   = 8'hA5;
    apply_rst();

    // Pre-check: parity interrupt low after reset
    if (vif.intr_rx_parity_err_o !== 1'b0) begin
      ok = 1'b0;
      reason = "parity_intr_high_after_reset";
    end

    // Enable parity checking (even), rx, NCO for ~16 clks/bit
    wr(tb_pkg::UART_INTR_ENABLE_OFFSET, 32'h1 << tb_pkg::INTR_RX_PARITY_ERR);
    wr(tb_pkg::UART_CTRL_OFFSET,
       {16'hFFFF, 16'h0} | 32'h20 | tb_pkg::CTRL_RX_EN);
    rd(tb_pkg::UART_CTRL_OFFSET, rdv);
    if ((rdv & 32'h22) !== 32'h22) begin
      ok = 1'b0;
      reason = "ctrl_readback_mismatch";
    end
    repeat (20) @(posedge vif.clk_i);

    // Send frame with wrong parity (even parity expected)
    bad_par = ~(^data);
    rxb(1'b0, 16);
    for (int i = 0; i < 8; i++) rxb(data[i], 16);
    rxb(bad_par, 16);
    rxb(1'b1, 16);
    n = 0;
    while (!vif.intr_rx_parity_err_o && n < 200) begin
      @(posedge vif.clk_i);
      n++;
    end
    if (vif.intr_rx_parity_err_o !== 1'b1) begin
      ok = 1'b0;
      reason = "intr_rx_parity_err_not_asserted";
    end

    // No other interrupts concurrently (others are disabled)
    cur = {vif.intr_tx_empty_o, vif.intr_rx_parity_err_o, vif.intr_rx_timeout_o,
           vif.intr_rx_break_err_o, vif.intr_rx_frame_err_o, vif.intr_rx_overflow_o,
           vif.intr_tx_done_o, vif.intr_rx_watermark_o, vif.intr_tx_watermark_o};
    if ((cur & ~(9'h1 << tb_pkg::INTR_RX_PARITY_ERR)) !== 9'h0) begin
      ok = 1'b0;
      reason = "unexpected_concurrent_interrupt";
    end

    // INTR_STATE bit set
    rd(tb_pkg::UART_INTR_STATE_OFFSET, rdv);
    if (rdv[tb_pkg::INTR_RX_PARITY_ERR] !== 1'b1) begin
      ok = 1'b0;
      reason = "intr_state_parity_bit_not_set";
    end

    // Clear via W1C and check deassertion
    wr(tb_pkg::UART_INTR_STATE_OFFSET, 32'h1 << tb_pkg::INTR_RX_PARITY_ERR);
    repeat (4) @(posedge vif.clk_i);
    if (vif.intr_rx_parity_err_o !== 1'b0) begin
      ok = 1'b0;
      reason = "intr_not_cleared_by_w1c";
    end

    if (ok) begin
      $display("TEST_RESULT: test_005_intent_ai_interrupt_rx_parity_err_basic PASS");
      pass_count++;
    end else begin
      $display("TEST_RESULT: test_005_intent_ai_interrupt_rx_parity_err_basic FAIL reason=%s",
               reason);
      fail_count++;
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_005_intent_ai_interrupt_rx_parity_err_basic(pass_count, fail_count);
  endtask

endmodule

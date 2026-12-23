module test_cases_part_08 (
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

  task automatic test_008_intent_ai_register_timeout_ctrl_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd;
    logic [31:0] exp;
    string reason;
    int unsigned errs;
    int unsigned n;
    logic [31:0] vals [4];
    errs = 0;
    reason = "";

    // Reset
    vif.rst_ni   = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i     = tlul_pkg::TL_H2D_DEFAULT;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);

    // Reset value check
    tl_xfer(1'b0, tb_pkg::UART_TIMEOUT_CTRL_OFFSET, 32'h0, rd);
    if (rd !== 32'h0) begin
      errs++;
      reason = "reset_value_mismatch";
    end

    // Write/readback of representative values, reserved bits written as 1
    vals[0] = 32'h8000_0004;
    vals[1] = 32'h80FF_FFFF;
    vals[2] = 32'hFFFF_FFFF;
    vals[3] = 32'h0000_0123;
    for (int i = 0; i < 4; i++) begin
      tl_xfer(1'b1, tb_pkg::UART_TIMEOUT_CTRL_OFFSET, vals[i], rd);
      tl_xfer(1'b0, tb_pkg::UART_TIMEOUT_CTRL_OFFSET, 32'h0, rd);
      exp = vals[i] & tb_pkg::UART_TIMEOUT_CTRL_RESET_MASK;
      if (rd !== exp) begin
        errs++;
        reason = "readback_mismatch";
      end
      if (rd[30:24] !== 7'h0) begin
        errs++;
        reason = "reserved_bits_nonzero";
      end
    end

    // Configure RX timeout behavior: 64 clks/bit, timeout 4 bit times
    tl_xfer(1'b1, tb_pkg::UART_CTRL_OFFSET, 32'h4000_0002, rd);
    tl_xfer(1'b1, tb_pkg::UART_INTR_STATE_OFFSET, 32'h1ff, rd);
    tl_xfer(1'b1, tb_pkg::UART_INTR_ENABLE_OFFSET, 32'h1 << tb_pkg::INTR_RX_TIMEOUT, rd);
    tl_xfer(1'b1, tb_pkg::UART_TIMEOUT_CTRL_OFFSET, 32'h8000_0004, rd);
    repeat (20) @(posedge vif.clk_i);

    if (vif.intr_rx_timeout_o !== 1'b0) begin
      errs++;
      reason = "timeout_early";
    end

    // Send one frame, leave in RX FIFO, then idle
    vif.cio_rx_i = 1'b0;
    repeat (64) @(posedge vif.clk_i);
    for (int i = 0; i < 8; i++) begin
      vif.cio_rx_i = (8'hA5 >> i) & 1'b1;
      repeat (64) @(posedge vif.clk_i);
    end
    vif.cio_rx_i = 1'b1;
    repeat (128) @(posedge vif.clk_i);

    n = 0;
    while (vif.intr_rx_timeout_o !== 1'b1 && n < 6000) begin
      @(posedge vif.clk_i);
      n++;
    end
    if (vif.intr_rx_timeout_o !== 1'b1) begin
      errs++;
      reason = "no_rx_timeout_interrupt";
    end

    // INTR_STATE should show the timeout bit
    tl_xfer(1'b0, tb_pkg::UART_INTR_STATE_OFFSET, 32'h0, rd);
    if (rd[tb_pkg::INTR_RX_TIMEOUT] !== 1'b1) begin
      errs++;
      reason = "intr_state_timeout_clear";
    end

    // No bus error response expected
    if (vif.tl_o.d_error === 1'b1) begin
      errs++;
      reason = "unexpected_d_error";
    end

    // Disable and clear
    tl_xfer(1'b1, tb_pkg::UART_TIMEOUT_CTRL_OFFSET, 32'h0, rd);
    tl_xfer(1'b1, tb_pkg::UART_INTR_STATE_OFFSET, 32'h1 << tb_pkg::INTR_RX_TIMEOUT, rd);

    if (errs == 0) begin
      pass_count++;
      $display("TEST_RESULT: test_008_intent_ai_register_timeout_ctrl_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_008_intent_ai_register_timeout_ctrl_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_008_intent_ai_register_timeout_ctrl_basic(pass_count, fail_count);
  endtask

endmodule

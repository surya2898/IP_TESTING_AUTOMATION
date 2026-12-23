module test_cases_part_01 (
  tb_if vif
);
  import tb_pkg::*;

  task automatic p01_access(input logic write, input logic [31:0] addr,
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

  task automatic p01_wr(input logic [31:0] addr, input logic [31:0] data);
    logic [31:0] unused_rd;
    p01_access(1'b1, addr, data, unused_rd);
  endtask

  task automatic p01_rd(input logic [31:0] addr, output logic [31:0] data);
    p01_access(1'b0, addr, 32'h0, data);
  endtask

  task automatic test_001_intent_ai_interrupt_rx_break_err_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    string reason;
    logic [31:0] rd;
    logic [31:0] ctrl_val;
    int unsigned n;
    bit seen;
    reason = "";

    // Reset
    vif.rst_ni   = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i     = tlul_pkg::TL_H2D_DEFAULT;
    vif.alert_rx_i = '0;
    vif.racl_policies_i = '0;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);

    if (vif.intr_rx_break_err_o !== 1'b0) reason = "break intr not low after reset";

    // Configure: RX enable, fast NCO, enable break interrupt
    ctrl_val = CTRL_RX_EN | (32'h4000 << 16);
    p01_wr(UART_CTRL_OFFSET, ctrl_val);
    p01_wr(UART_INTR_ENABLE_OFFSET, 32'h1 << INTR_RX_BREAK_ERR);
    p01_rd(UART_CTRL_OFFSET, rd);
    if (reason == "" && ((rd & UART_CTRL_RESET_MASK) !== (ctrl_val & UART_CTRL_RESET_MASK)))
      reason = "CTRL readback mismatch";

    // Drive break: hold rx low
    vif.cio_rx_i = 1'b0;
    seen = 1'b0;
    n = 0;
    while (!seen && n < 20000) begin
      @(posedge vif.clk_i);
      if (vif.intr_rx_break_err_o === 1'b1) seen = 1'b1;
      n++;
    end
    if (reason == "" && !seen) reason = "intr_rx_break_err_o not asserted";

    // Release line; interrupt must stay asserted (sticky)
    vif.cio_rx_i = 1'b1;
    repeat (200) @(posedge vif.clk_i);
    if (reason == "" && vif.intr_rx_break_err_o !== 1'b1)
      reason = "break intr dropped before SW clear";

    // INTR_STATE bit check
    p01_rd(UART_INTR_STATE_OFFSET, rd);
    if (reason == "" && rd[INTR_RX_BREAK_ERR] !== 1'b1)
      reason = "INTR_STATE break bit not set";

    // Clear via W1C
    p01_wr(UART_INTR_STATE_OFFSET, 32'h1 << INTR_RX_BREAK_ERR);
    repeat (5) @(posedge vif.clk_i);
    if (reason == "" && vif.intr_rx_break_err_o !== 1'b0)
      reason = "break intr not cleared by SW";

    if ($isunknown({vif.cio_tx_o, vif.cio_tx_en_o, vif.tl_o.a_ready}) && reason == "")
      reason = "X on outputs";

    if (reason == "") begin
      pass_count++;
      $display("TEST_RESULT: test_001_intent_ai_interrupt_rx_break_err_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_001_intent_ai_interrupt_rx_break_err_basic FAIL reason=%s",
               reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_001_intent_ai_interrupt_rx_break_err_basic(pass_count, fail_count);
  endtask

endmodule

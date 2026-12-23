module test_cases_part_12 (
  tb_if vif
);

  task automatic tl_rw(input logic write, input logic [31:0] addr,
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
    err   = vif.tl_o.d_error | (guard >= 1000);
    @(posedge vif.clk_i);
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
  endtask

  task automatic test_012_intent_ai_register_val_basic(inout int unsigned pass_count,
                                                       inout int unsigned fail_count);
    logic [31:0] v0, v1, v2, dummy;
    logic e0, e1, e2, e3;
    string reason;
    reason = "";

    vif.rst_ni   = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i     = tlul_pkg::TL_H2D_DEFAULT;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);

    // Reset value of VAL
    tl_rw(1'b0, tb_pkg::UART_VAL_OFFSET, 32'h0, v0, e0);
    if (e0) reason = "read error at reset";
    else if (v0 !== 32'h0) reason = "VAL not zero after reset";

    // Enable RX with fast NCO so oversampling runs quickly
    tl_rw(1'b1, tb_pkg::UART_CTRL_OFFSET, {16'h8000, 16'h0002}, dummy, e3);
    if (e3 && reason == "") reason = "CTRL write error";

    // Hold RX low, then sample VAL
    vif.cio_rx_i = 1'b0;
    repeat (200) @(posedge vif.clk_i);
    tl_rw(1'b0, tb_pkg::UART_VAL_OFFSET, 32'h0, v1, e1);

    // Hold RX high, then sample VAL
    vif.cio_rx_i = 1'b1;
    repeat (200) @(posedge vif.clk_i);
    tl_rw(1'b0, tb_pkg::UART_VAL_OFFSET, 32'h0, v2, e2);

    // Write to read-only VAL must not change reserved bits
    tl_rw(1'b1, tb_pkg::UART_VAL_OFFSET, 32'hFFFF_FFFF, dummy, e3);
    tl_rw(1'b0, tb_pkg::UART_VAL_OFFSET, 32'h0, dummy, e3);

    if (reason == "") begin
      if (e1 || e2) reason = "error response on VAL read";
      else if (v1[31:16] !== 16'h0 || v2[31:16] !== 16'h0 || dummy[31:16] !== 16'h0)
        reason = "VAL reserved bits nonzero";
      else if (v1[15:0] !== 16'h0000) reason = "VAL_RX not zero for rx low";
      else if (v2[15:0] !== 16'hFFFF) reason = "VAL_RX not all ones for rx high";
    end

    if (reason == "") begin
      pass_count++;
      $display("TEST_RESULT: test_012_intent_ai_register_val_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_012_intent_ai_register_val_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_012_intent_ai_register_val_basic(pass_count, fail_count);
  endtask

endmodule

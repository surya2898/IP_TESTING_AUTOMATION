module test_cases_part_04 (
  tb_if vif
);
  import tb_pkg::*;

  task automatic tl_wr(input logic [31:0] addr, input logic [31:0] data);
    int unsigned cnt;
    @(posedge vif.clk_i);
    vif.tl_i.a_valid   <= 1'b1;
    vif.tl_i.a_opcode  <= tlul_pkg::PutFullData;
    vif.tl_i.a_param   <= 3'h0;
    vif.tl_i.a_size    <= 2'h2;
    vif.tl_i.a_source  <= 8'h0;
    vif.tl_i.a_address <= addr;
    vif.tl_i.a_mask    <= 4'hf;
    vif.tl_i.a_data    <= data;
    vif.tl_i.a_user    <= tl_a_user_for(tlul_pkg::PutFullData, addr, 4'hf, data);
    vif.tl_i.d_ready   <= 1'b1;
    cnt = 0;
    do begin
      @(posedge vif.clk_i);
      cnt++;
    end while (!vif.tl_o.a_ready && cnt < TIMEOUT_CYCLES);
    vif.tl_i.a_valid <= 1'b0;
    cnt = 0;
    while (!vif.tl_o.d_valid && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      cnt++;
    end
    @(posedge vif.clk_i);
  endtask

  task automatic tl_rd(input logic [31:0] addr, output logic [31:0] data);
    int unsigned cnt;
    @(posedge vif.clk_i);
    vif.tl_i.a_valid   <= 1'b1;
    vif.tl_i.a_opcode  <= tlul_pkg::Get;
    vif.tl_i.a_param   <= 3'h0;
    vif.tl_i.a_size    <= 2'h2;
    vif.tl_i.a_source  <= 8'h0;
    vif.tl_i.a_address <= addr;
    vif.tl_i.a_mask    <= 4'hf;
    vif.tl_i.a_data    <= 32'h0;
    vif.tl_i.a_user    <= tl_a_user_for(tlul_pkg::Get, addr, 4'hf, 32'h0);
    vif.tl_i.d_ready   <= 1'b1;
    cnt = 0;
    do begin
      @(posedge vif.clk_i);
      cnt++;
    end while (!vif.tl_o.a_ready && cnt < TIMEOUT_CYCLES);
    vif.tl_i.a_valid <= 1'b0;
    cnt = 0;
    while (!vif.tl_o.d_valid && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      cnt++;
    end
    data = vif.tl_o.d_data;
    @(posedge vif.clk_i);
  endtask

  task automatic do_reset();
    vif.init_inputs();
    vif.rst_ni          = 1'b0;
    vif.rst_shadowed_ni = 1'b0;
    vif.rst_edn_ni      = 1'b0;
    repeat (RESET_CYCLES) @(posedge vif.clk_i);
    vif.rst_ni          = 1'b1;
    vif.rst_shadowed_ni = 1'b1;
    vif.rst_edn_ni      = 1'b1;
    repeat (RESET_CYCLES) @(posedge vif.clk_i);
  endtask

  task automatic test_004_intent_ai_register_err_code_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd;
    logic [31:0] ctrl;
    bit ok;
    string reason;
    ok = 1'b1;
    reason = "";

    do_reset();

    // Reset value
    tl_rd(ERR_CODE_OFFSET, rd);
    if (rd !== ERR_CODE_RESET_DEFAULT) begin
      ok = 1'b0;
      reason = "err_code_reset_value";
    end

    // Invalid operation: generate SW output while still in Reset state
    ctrl = make_control(OP_GENERATE_SW_OUTPUT, CDI_SEALING, DEST_NONE);
    tl_wr(CONTROL_SHADOWED_OFFSET, ctrl);
    tl_wr(CONTROL_SHADOWED_OFFSET, ctrl);
    tl_wr(START_OFFSET, 32'h1);
    repeat (50) @(posedge vif.clk_i);
    tl_rd(ERR_CODE_OFFSET, rd);
    if ((rd & ~ERR_CODE_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "err_code_reserved_nonzero_after_invalid_op";
    end
    if (ok && rd[0] !== 1'b1) begin
      ok = 1'b0;
      reason = "invalid_op_not_set";
    end

    // Invalid KMAC input: drive error response from KMAC
    vif.kmac_data_i.req_ready  = 1'b1;
    vif.kmac_data_i.rsp_valid  = 1'b1;
    vif.kmac_data_i.error      = 1'b1;
    vif.kmac_data_i.rsp_finish = 1'b1;
    repeat (4) @(posedge vif.clk_i);
    vif.kmac_data_i = '0;
    tl_rd(ERR_CODE_OFFSET, rd);
    if ((rd & ~ERR_CODE_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "err_code_reserved_nonzero_after_kmac";
    end

    // Shadow update error: two mismatching writes to CONTROL_SHADOWED
    tl_wr(CONTROL_SHADOWED_OFFSET, make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE));
    tl_wr(CONTROL_SHADOWED_OFFSET, make_control(OP_DISABLE, CDI_ATTESTATION, DEST_AES));
    repeat (10) @(posedge vif.clk_i);
    tl_rd(ERR_CODE_OFFSET, rd);
    if ((rd & ~ERR_CODE_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "err_code_reserved_nonzero_after_shadow";
    end

    // Write-1-to-clear each field and verify
    tl_wr(ERR_CODE_OFFSET, 32'h1);
    tl_rd(ERR_CODE_OFFSET, rd);
    if (rd[0] !== 1'b0) begin
      ok = 1'b0;
      reason = "invalid_op_not_cleared";
    end
    tl_wr(ERR_CODE_OFFSET, 32'h2);
    tl_rd(ERR_CODE_OFFSET, rd);
    if (rd[1] !== 1'b0) begin
      ok = 1'b0;
      reason = "invalid_kmac_not_cleared";
    end
    tl_wr(ERR_CODE_OFFSET, 32'h4);
    tl_rd(ERR_CODE_OFFSET, rd);
    if (rd[2] !== 1'b0) begin
      ok = 1'b0;
      reason = "invalid_shadow_not_cleared";
    end
    if ((rd & ~ERR_CODE_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "err_code_reserved_nonzero_final";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_004_intent_ai_register_err_code_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_004_intent_ai_register_err_code_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_004_intent_ai_register_err_code_basic(pass_count, fail_count);
  endtask

endmodule

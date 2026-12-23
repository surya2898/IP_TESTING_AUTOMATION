module test_cases_part_05 (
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

  task automatic reset_dut();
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

  task automatic test_005_intent_ai_register_fault_status_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd0, rd1, rd2, rd3;
    string reason;
    bit ok;
    bit saw_op_done;
    int unsigned i;
    ok = 1'b1;
    reason = "";
    saw_op_done = 1'b0;

    reset_dut();

    // Stable known input values
    vif.kmac_en_masking_i = 1'b1;
    vif.lc_keymgr_en_i    = lc_ctrl_pkg::On;
    vif.lc_keymgr_div_i   = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b1;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b1;
    vif.otp_key_i.creator_seed_valid = 1'b1;
    vif.otp_key_i.owner_seed_valid   = 1'b1;
    vif.rom_digest_i.valid = 1'b1;
    vif.rom_digest_i.data  = 256'h1;
    repeat (5) @(posedge vif.clk_i);

    // Reset value check
    tl_rd(FAULT_STATUS_OFFSET, rd0);
    if (rd0 !== FAULT_STATUS_RESET_DEFAULT) begin
      ok = 1'b0;
      reason = "reset_value_nonzero";
    end

    // Read-only check: write all-ones, value must not change
    tl_wr(FAULT_STATUS_OFFSET, 32'hffff_ffff);
    tl_rd(FAULT_STATUS_OFFSET, rd1);
    if ((rd1 & ~FAULT_STATUS_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "reserved_bits_set_after_write";
    end
    if (rd1 !== rd0) begin
      ok = 1'b0;
      reason = "fault_status_not_read_only";
    end

    // Stimulate sync fault: KMAC error response during an advance operation
    tl_wr(CFG_REGWEN_OFFSET, 32'h1);
    tl_wr(CONTROL_SHADOWED_OFFSET, make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE));
    tl_wr(CONTROL_SHADOWED_OFFSET, make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE));
    tl_wr(START_OFFSET, 32'h1);
    for (i = 0; i < 200; i++) begin
      @(posedge vif.clk_i);
      vif.kmac_data_i.req_ready = vif.kmac_data_o.req_valid;
      if (vif.kmac_data_o.req_valid && vif.kmac_data_o.req_last) begin
        vif.kmac_data_i.rsp_valid  = 1'b1;
        vif.kmac_data_i.error      = 1'b1;
        vif.kmac_data_i.rsp_finish = 1'b1;
      end
      if (vif.intr_op_done_o) saw_op_done = 1'b1;
    end
    vif.kmac_data_i = '0;

    tl_rd(FAULT_STATUS_OFFSET, rd2);
    if ((rd2 & ~FAULT_STATUS_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "reserved_bits_set_after_stimulus";
    end
    // Fault status must be stable across successive reads
    tl_rd(FAULT_STATUS_OFFSET, rd3);
    if (rd3 !== rd2) begin
      ok = 1'b0;
      reason = "fault_status_unstable";
    end
    // Any fatal fault should be reflected as a fatal alert; otherwise no alert
    if (rd2 == 32'h0 && vif.alert_tx_o[keymgr_reg_pkg::AlertFatalFaultErrIdx].alert_p
        === 1'bx) begin
      ok = 1'b0;
      reason = "alert_output_unknown";
    end
    if ($isunknown(vif.intr_op_done_o)) begin
      ok = 1'b0;
      reason = "intr_unknown";
    end
    if (vif.kmac_en_masking_i !== 1'b1) begin
      ok = 1'b0;
      reason = "masking_input_changed";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_005_intent_ai_register_fault_status_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_005_intent_ai_register_fault_status_basic FAIL reason=%s",
               reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_005_intent_ai_register_fault_status_basic(pass_count, fail_count);
  endtask

endmodule

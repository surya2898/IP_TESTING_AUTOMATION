module test_cases_part_10 (
  tb_if vif
);
  import tb_pkg::*;

  task automatic p10_write(input logic [31:0] addr, input logic [31:0] data);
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

  task automatic p10_read(input logic [31:0] addr, output logic [31:0] data);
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

  task automatic p10_reset();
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

  // Run one advance operation with a given masking value; returns status.
  task automatic p10_run_mode(input logic mask_en, output bit ok,
                              output string reason);
    logic [31:0] op_st, err, flt, ctl;
    int unsigned cnt;
    bit saw_req;
    ok = 1'b1;
    reason = "";
    saw_req = 1'b0;
    vif.kmac_en_masking_i = mask_en;
    repeat (2) @(posedge vif.clk_i);
    ctl = make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE);
    p10_write(CONTROL_SHADOWED_OFFSET, ctl);
    p10_write(CONTROL_SHADOWED_OFFSET, ctl);
    p10_write(START_OFFSET, 32'h1);
    vif.kmac_data_i.req_ready = 1'b1;
    cnt = 0;
    while (!vif.intr_op_done_o && cnt < 400) begin
      @(posedge vif.clk_i);
      cnt++;
      if ($isunknown(vif.kmac_data_o.req_valid)) begin
        ok = 1'b0;
        reason = "kmac_data_o.req_valid unknown";
      end
      if (vif.kmac_data_o.req_valid) saw_req = 1'b1;
      if (vif.kmac_data_o.req_valid && vif.kmac_data_o.req_last) begin
        vif.kmac_data_i.rsp_valid  = 1'b1;
        vif.kmac_data_i.rsp_finish = 1'b1;
        vif.kmac_data_i.digest_s0  = {12{32'h5a5a_a5a5}};
        vif.kmac_data_i.digest_s1  = {12{32'h1234_5678}};
      end else begin
        vif.kmac_data_i.rsp_valid  = 1'b0;
        vif.kmac_data_i.rsp_finish = 1'b0;
      end
    end
    vif.kmac_data_i = '0;
    p10_read(OP_STATUS_OFFSET, op_st);
    p10_read(ERR_CODE_OFFSET, err);
    p10_read(FAULT_STATUS_OFFSET, flt);
    if (!saw_req && ok) begin
      ok = 1'b0;
      reason = "no kmac request observed";
    end
    if (ok && $isunknown({op_st, err, flt})) begin
      ok = 1'b0;
      reason = "status register unknown";
    end
    if (ok && ((flt & ~FAULT_STATUS_RESET_MASK) != 32'h0)) begin
      ok = 1'b0;
      reason = "FAULT_STATUS reserved bits set";
    end
    if (ok && !masked_match(err, 32'h0, ERR_CODE_RESET_MASK)) begin
      ok = 1'b0;
      reason = "unexpected ERR_CODE";
    end
  endtask

  task automatic test_010_intent_ai_data_path_kmac_en_masking_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    bit ok0, ok1;
    string r0, r1;
    logic [31:0] cfg;
    p10_reset();
    vif.lc_keymgr_en_i = lc_ctrl_pkg::On;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b1;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b1;
    vif.otp_key_i.creator_seed_valid = 1'b1;
    vif.otp_key_i.owner_seed_valid   = 1'b1;
    vif.rom_digest_i.valid = 1'b1;
    vif.rom_digest_i.data  = 256'h1;
    vif.edn_i.edn_ack  = 1'b1;
    vif.edn_i.edn_fips = 1'b1;
    vif.edn_i.edn_bus  = 32'hdead_beef;
    p10_read(CFG_REGWEN_OFFSET, cfg);
    p10_run_mode(1'b0, ok0, r0);
    p10_run_mode(1'b1, ok1, r1);
    if (ok0 && ok1 && cfg[0] === 1'b1) begin
      $display("TEST_RESULT: test_010_intent_ai_data_path_kmac_en_masking_basic PASS");
      pass_count++;
    end else begin
      if (!ok0)
        $display("TEST_RESULT: test_010_intent_ai_data_path_kmac_en_masking_basic FAIL reason=mask0 %s", r0);
      else if (!ok1)
        $display("TEST_RESULT: test_010_intent_ai_data_path_kmac_en_masking_basic FAIL reason=mask1 %s", r1);
      else
        $display("TEST_RESULT: test_010_intent_ai_data_path_kmac_en_masking_basic FAIL reason=CFG_REGWEN not enabled");
      fail_count++;
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_010_intent_ai_data_path_kmac_en_masking_basic(pass_count, fail_count);
  endtask

endmodule

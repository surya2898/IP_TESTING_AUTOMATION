module test_cases_part_07 (
  tb_if vif
);
  import tb_pkg::*;

  task automatic tl_wr(input logic [31:0] addr, input logic [31:0] data);
    int unsigned cnt;
    @(posedge vif.clk_i);
    vif.tl_i.a_valid   = 1'b1;
    vif.tl_i.a_opcode  = tlul_pkg::PutFullData;
    vif.tl_i.a_param   = 3'h0;
    vif.tl_i.a_size    = 2'h2;
    vif.tl_i.a_source  = 8'h0;
    vif.tl_i.a_address = addr;
    vif.tl_i.a_mask    = 4'hf;
    vif.tl_i.a_data    = data;
    vif.tl_i.a_user    = tl_a_user_for(tlul_pkg::PutFullData, addr, 4'hf, data);
    vif.tl_i.d_ready   = 1'b1;
    cnt = 0;
    do begin
      @(posedge vif.clk_i);
      cnt++;
    end while (!vif.tl_o.a_ready && cnt < TIMEOUT_CYCLES);
    vif.tl_i.a_valid = 1'b0;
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
    vif.tl_i.a_valid   = 1'b1;
    vif.tl_i.a_opcode  = tlul_pkg::Get;
    vif.tl_i.a_param   = 3'h0;
    vif.tl_i.a_size    = 2'h2;
    vif.tl_i.a_source  = 8'h0;
    vif.tl_i.a_address = addr;
    vif.tl_i.a_mask    = 4'hf;
    vif.tl_i.a_data    = 32'h0;
    vif.tl_i.a_user    = tl_a_user_for(tlul_pkg::Get, addr, 4'hf, 32'h0);
    vif.tl_i.d_ready   = 1'b1;
    cnt = 0;
    do begin
      @(posedge vif.clk_i);
      cnt++;
    end while (!vif.tl_o.a_ready && cnt < TIMEOUT_CYCLES);
    vif.tl_i.a_valid = 1'b0;
    cnt = 0;
    while (!vif.tl_o.d_valid && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      cnt++;
    end
    data = vif.tl_o.d_data;
    @(posedge vif.clk_i);
  endtask

  task automatic test_007_intent_ai_data_path_edn_basic(inout int unsigned pass_count,
                                                        inout int unsigned fail_count);
    string       reason;
    bit          ok;
    bit          edn_seen;
    bit          done;
    int unsigned cnt;
    logic [31:0] op_status;
    logic [31:0] err_code;
    logic [31:0] fault_status;
    logic [31:0] ctrl;

    ok       = 1'b1;
    reason   = "";
    edn_seen = 1'b0;
    done     = 1'b0;

    // Reset and drive valid inputs
    vif.init_inputs();
    vif.lc_keymgr_en_i = lc_ctrl_pkg::On;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b1;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b1;
    vif.otp_key_i.creator_seed_valid = 1'b1;
    vif.otp_key_i.owner_seed_valid   = 1'b1;
    vif.rom_digest_i.valid = 1'b1;
    vif.rom_digest_i.data  = 256'h1;
    vif.rst_ni          = 1'b0;
    vif.rst_shadowed_ni = 1'b0;
    vif.rst_edn_ni      = 1'b0;
    repeat (RESET_CYCLES) @(posedge vif.clk_i);
    vif.rst_ni          = 1'b1;
    vif.rst_shadowed_ni = 1'b1;
    vif.rst_edn_ni      = 1'b1;
    repeat (RESET_CYCLES) @(posedge vif.clk_i);

    if ($isunknown(vif.edn_o.edn_req)) begin
      ok = 1'b0;
      reason = "edn_req_unknown_after_reset";
    end

    // Configure advance operation (shadowed register written twice), then start
    ctrl = make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE);
    tl_wr(CONTROL_SHADOWED_OFFSET, ctrl);
    tl_wr(CONTROL_SHADOWED_OFFSET, ctrl);
    tl_wr(START_OFFSET, 32'h1);

    // Respond to EDN requests until op done
    cnt = 0;
    while (!done && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      cnt++;
      if (vif.edn_o.edn_req) begin
        edn_seen = 1'b1;
        vif.edn_i.edn_ack  = 1'b1;
        vif.edn_i.edn_fips = 1'b1;
        vif.edn_i.edn_bus  = 32'hA5A5_0000 + cnt[15:0];
      end else begin
        vif.edn_i = '0;
      end
      // Provide KMAC responses so the operation can complete
      vif.kmac_data_i.req_ready = 1'b1;
      if (vif.kmac_data_o.req_valid && vif.kmac_data_o.req_last) begin
        vif.kmac_data_i.rsp_valid  = 1'b1;
        vif.kmac_data_i.rsp_finish = 1'b1;
        vif.kmac_data_i.digest_s0  = {12{32'h1234_5678}};
        vif.kmac_data_i.digest_s1  = {12{32'h0F0F_0F0F}};
      end else begin
        vif.kmac_data_i.rsp_valid  = 1'b0;
        vif.kmac_data_i.rsp_finish = 1'b0;
      end
      if (vif.intr_op_done_o) done = 1'b1;
    end
    vif.edn_i = '0;
    vif.kmac_data_i = '0;

    if (!done) begin
      ok = 1'b0;
      reason = "intr_op_done_timeout";
    end

    tl_rd(OP_STATUS_OFFSET, op_status);
    tl_rd(ERR_CODE_OFFSET, err_code);
    tl_rd(FAULT_STATUS_OFFSET, fault_status);

    if (ok && done && (op_status[1:0] == 2'h3)) begin
      ok = 1'b0;
      reason = "op_status_error";
    end
    if (ok && (err_code & ERR_CODE_RESET_MASK) != 32'h0) begin
      ok = 1'b0;
      reason = "unexpected_err_code";
    end
    if (ok && (fault_status & FAULT_STATUS_RESET_MASK) != 32'h0) begin
      ok = 1'b0;
      reason = "unexpected_fault_status";
    end
    if (ok && $isunknown(vif.edn_o.edn_req)) begin
      ok = 1'b0;
      reason = "edn_req_unknown";
    end
    if (edn_seen) $display("INFO: EDN request observed and acknowledged");

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_007_intent_ai_data_path_edn_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_007_intent_ai_data_path_edn_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_007_intent_ai_data_path_edn_basic(pass_count, fail_count);
  endtask

endmodule

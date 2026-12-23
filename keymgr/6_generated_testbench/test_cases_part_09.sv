module test_cases_part_09 (
  tb_if vif
);
  import tb_pkg::*;

  task automatic p9_tl_write(input logic [31:0] addr, input logic [31:0] data);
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

  task automatic p9_tl_read(input logic [31:0] addr, output logic [31:0] data);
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

  task automatic p9_any_alert(output bit any);
    any = 1'b0;
    for (int i = 0; i < keymgr_reg_pkg::NumAlerts; i++) begin
      if (vif.alert_tx_o[i].alert_p && !vif.alert_tx_o[i].alert_n) any = 1'b1;
    end
  endtask

  task automatic test_009_intent_ai_data_path_kmac_data_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    string       reason;
    bit          ok;
    bit          done;
    bit          alert_seen;
    bit          req_seen;
    int unsigned cnt;
    logic [31:0] rd_err;
    logic [31:0] rd_fault;

    ok     = 1'b1;
    reason = "";
    done   = 1'b0;
    req_seen = 1'b0;

    // Reset and drive stable defaults
    vif.init_inputs();
    vif.rst_ni          = 1'b0;
    vif.rst_shadowed_ni = 1'b0;
    vif.rst_edn_ni      = 1'b0;
    repeat (RESET_CYCLES) @(posedge vif.clk_i);
    vif.rst_ni          = 1'b1;
    vif.rst_shadowed_ni = 1'b1;
    vif.rst_edn_ni      = 1'b1;
    repeat (RESET_CYCLES) @(posedge vif.clk_i);

    vif.kmac_en_masking_i = 1'b1;
    vif.lc_keymgr_en_i    = lc_ctrl_pkg::On;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b1;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b1;
    vif.otp_key_i.creator_seed_valid = 1'b1;
    vif.otp_key_i.owner_seed_valid   = 1'b1;
    vif.otp_key_i.creator_root_key_share0 = 256'h1111;
    vif.otp_key_i.creator_root_key_share1 = 256'h2222;
    vif.rom_digest_i.valid = 1'b1;
    vif.rom_digest_i.data  = 256'h5A5A;
    vif.kmac_data_i        = '0;

    if ($isunknown(vif.kmac_data_o.req_valid)) begin
      ok = 1'b0;
      reason = "kmac_data_o.req_valid unknown after reset";
    end

    // Configure and start an advance operation (shadowed register written twice)
    p9_tl_write(CONTROL_SHADOWED_OFFSET, make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE));
    p9_tl_write(CONTROL_SHADOWED_OFFSET, make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE));
    p9_tl_write(START_OFFSET, 32'h1);

    // Respond to KMAC requests with representative app_rsp_t stimulus
    cnt = 0;
    while (!vif.intr_op_done_o && cnt < TIMEOUT_CYCLES) begin
      vif.kmac_data_i.req_ready = 1'b1;
      if (vif.kmac_data_o.req_valid) begin
        req_seen = 1'b1;
        if (vif.kmac_data_o.req_last) begin
          vif.kmac_data_i.rsp_valid  = 1'b1;
          vif.kmac_data_i.digest_s0  = {12{32'hA5A5_0001}};
          vif.kmac_data_i.digest_s1  = {12{32'h5A5A_0002}};
          vif.kmac_data_i.error      = 1'b0;
          vif.kmac_data_i.rsp_finish = 1'b1;
        end
      end else begin
        vif.kmac_data_i.rsp_valid  = 1'b0;
        vif.kmac_data_i.rsp_finish = 1'b0;
      end
      @(posedge vif.clk_i);
      if ($isunknown(vif.kmac_data_o.req_valid)) begin
        ok = 1'b0;
        reason = "kmac_data_o.req_valid became unknown";
      end
      cnt++;
    end
    done = vif.intr_op_done_o;
    vif.kmac_data_i = '0;

    p9_any_alert(alert_seen);
    p9_tl_read(ERR_CODE_OFFSET, rd_err);
    p9_tl_read(FAULT_STATUS_OFFSET, rd_fault);

    if (ok && !done) begin
      ok = 1'b0;
      reason = "intr_op_done_o not asserted";
    end
    if (ok && (rd_err & ~ERR_CODE_RESET_MASK) != 32'h0) begin
      ok = 1'b0;
      reason = "ERR_CODE reserved bits set";
    end
    if (ok && (rd_fault & ~FAULT_STATUS_RESET_MASK) != 32'h0) begin
      ok = 1'b0;
      reason = "FAULT_STATUS reserved bits set";
    end
    if (ok && (rd_err & ERR_CODE_RESET_MASK) != 32'h0) begin
      ok = 1'b0;
      reason = "unexpected ERR_CODE";
    end
    if (ok && (rd_fault & FAULT_STATUS_RESET_MASK) != 32'h0) begin
      ok = 1'b0;
      reason = "unexpected FAULT_STATUS";
    end
    if (ok && alert_seen) begin
      ok = 1'b0;
      reason = "unexpected alert";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_009_intent_ai_data_path_kmac_data_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_009_intent_ai_data_path_kmac_data_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_009_intent_ai_data_path_kmac_data_basic(pass_count, fail_count);
  endtask

endmodule

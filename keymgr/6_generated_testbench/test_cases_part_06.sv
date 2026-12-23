module test_cases_part_06 (
  tb_if vif
);
  import tb_pkg::*;

  string fail_reason;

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
    vif.lc_keymgr_en_i = lc_ctrl_pkg::On;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b1;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b1;
    vif.otp_key_i.creator_seed_valid = 1'b1;
    vif.otp_key_i.owner_seed_valid   = 1'b1;
    vif.otp_key_i.creator_root_key_share0 = 256'h1111;
    vif.otp_key_i.creator_root_key_share1 = 256'h2222;
    vif.rom_digest_i.valid = 1'b1;
    vif.rom_digest_i.data  = 256'h1;
    vif.flash_i.seeds = {2{256'h5A5A}};
  endtask

  // Run one op and service KMAC/EDN until op_done or timeout
  task automatic run_op(input logic [2:0] op, input logic [1:0] dest,
                        output bit done);
    int unsigned cnt;
    logic [31:0] v;
    v = make_control(op, CDI_SEALING, dest);
    tl_wr(CONTROL_SHADOWED_OFFSET, v);
    tl_wr(CONTROL_SHADOWED_OFFSET, v);
    tl_wr(START_OFFSET, 32'h1);
    done = 1'b0;
    cnt = 0;
    while (!done && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      vif.kmac_data_i.req_ready = 1'b1;
      if (vif.kmac_data_o.req_valid && vif.kmac_data_o.req_last) begin
        vif.kmac_data_i.rsp_valid  = 1'b1;
        vif.kmac_data_i.rsp_finish = 1'b1;
        vif.kmac_data_i.digest_s0  = {12{32'hA5A51234}};
        vif.kmac_data_i.digest_s1  = {12{32'h0F0F4321}};
      end else begin
        vif.kmac_data_i.rsp_valid  = 1'b0;
        vif.kmac_data_i.rsp_finish = 1'b0;
      end
      if (vif.edn_o.edn_req) begin
        vif.edn_i.edn_ack  = 1'b1;
        vif.edn_i.edn_fips = 1'b1;
        vif.edn_i.edn_bus  = 32'hC3A5_0F1E ^ cnt;
      end else begin
        vif.edn_i.edn_ack = 1'b0;
      end
      if (vif.intr_op_done_o) done = 1'b1;
      cnt++;
    end
    vif.kmac_data_i = '0;
    vif.edn_i       = '0;
  endtask

  task automatic test_006_intent_ai_data_path_aes_key_basic();
    bit          ok;
    bit          done;
    bit          alert_seen;
    logic [31:0] rd;
    ok = 1'b1;
    fail_reason = "";
    do_reset();

    // Enable interrupt and read idle status
    tl_wr(INTR_ENABLE_OFFSET, 32'h1);
    tl_rd(WORKING_STATE_OFFSET, rd);
    if (rd[2:0] !== 3'h0) begin
      ok = 1'b0;
      fail_reason = "working_state not Reset after reset";
    end
    tl_rd(ERR_CODE_OFFSET, rd);
    if (rd !== 32'h0) begin
      ok = 1'b0;
      fail_reason = "err_code nonzero before op";
    end

    // Advance from Reset to Init
    run_op(OP_ADVANCE, DEST_NONE, done);
    if (!done) begin
      ok = 1'b0;
      fail_reason = "advance op_done timeout";
    end
    tl_wr(INTR_STATE_OFFSET, 32'h1);
    tl_rd(OP_STATUS_OFFSET, rd);
    tl_wr(OP_STATUS_OFFSET, rd);
    tl_rd(WORKING_STATE_OFFSET, rd);
    if (ok && rd[2:0] === 3'h0) begin
      ok = 1'b0;
      fail_reason = "working_state did not advance";
    end

    // Generate hardware output to AES sideload
    if (ok) begin
      run_op(OP_GENERATE_HW_OUTPUT, DEST_AES, done);
      if (!done) begin
        ok = 1'b0;
        fail_reason = "aes generate op_done timeout";
      end
      repeat (4) @(posedge vif.clk_i);
      if ($isunknown(vif.aes_key_o.valid)) begin
        ok = 1'b0;
        fail_reason = "aes_key_o.valid unknown";
      end
      tl_rd(ERR_CODE_OFFSET, rd);
      if (rd[2:0] !== 3'h0) begin
        ok = 1'b0;
        fail_reason = "err_code set after aes generate";
      end
      tl_rd(FAULT_STATUS_OFFSET, rd);
      if (rd !== 32'h0) begin
        ok = 1'b0;
        fail_reason = "fault_status set";
      end
      tl_rd(OP_STATUS_OFFSET, rd);
      if (rd[1:0] === 2'h3) begin
        ok = 1'b0;
        fail_reason = "op_status reports error";
      end
      if (vif.aes_key_o.valid &&
          (vif.aes_key_o.key[0] === 256'h0 && vif.aes_key_o.key[1] === 256'h0)) begin
        ok = 1'b0;
        fail_reason = "aes_key_o valid with all-zero key";
      end
    end

    alert_seen = 1'b0;
    for (int i = 0; i < keymgr_reg_pkg::NumAlerts; i++) begin
      if (vif.alert_tx_o[i].alert_p && !vif.alert_tx_o[i].alert_n) alert_seen = 1'b1;
    end
    if (alert_seen) begin
      ok = 1'b0;
      fail_reason = "unexpected alert";
    end

    if (ok) $display("TEST_RESULT: test_006_intent_ai_data_path_aes_key_basic PASS");
    else    $display("TEST_RESULT: test_006_intent_ai_data_path_aes_key_basic FAIL reason=%s",
                     fail_reason);
    if (ok) pass_cnt_l++;
    else    fail_cnt_l++;
  endtask

  int unsigned pass_cnt_l;
  int unsigned fail_cnt_l;

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    pass_cnt_l = 0;
    fail_cnt_l = 0;
    test_006_intent_ai_data_path_aes_key_basic();
    pass_count += pass_cnt_l;
    fail_count += fail_cnt_l;
  endtask

endmodule

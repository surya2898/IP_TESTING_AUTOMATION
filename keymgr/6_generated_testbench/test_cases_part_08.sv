module test_cases_part_08 (
  tb_if vif
);
  import tb_pkg::*;

  task automatic wr(input logic [31:0] addr, input logic [31:0] data);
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

  task automatic rd(input logic [31:0] addr, output logic [31:0] data);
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

  task automatic test_008_intent_ai_data_path_flash_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] err_v;
    logic [31:0] flt_v;
    logic [31:0] op_v;
    logic [31:0] ctl_v;
    int unsigned cnt;
    bit done;
    bit ok;
    string reason;
    reason = "";
    ok = 1'b1;
    do_reset();

    // Stable idle inputs and valid sources
    vif.kmac_en_masking_i = 1'b1;
    vif.lc_keymgr_en_i    = lc_ctrl_pkg::On;
    vif.lc_keymgr_div_i   = 128'h1234_5678_9abc_def0_0fed_cba9_8765_4321;
    vif.otp_device_id_i   = 256'hD0D0_D0D0;
    vif.otp_key_i.creator_root_key_share0       = 256'h11;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b1;
    vif.otp_key_i.creator_root_key_share1       = 256'h22;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b1;
    vif.otp_key_i.creator_seed                  = 256'h33;
    vif.otp_key_i.creator_seed_valid            = 1'b1;
    vif.otp_key_i.owner_seed                    = 256'h44;
    vif.otp_key_i.owner_seed_valid              = 1'b1;
    vif.rom_digest_i.data  = 256'h5A5A;
    vif.rom_digest_i.valid = 1'b1;
    vif.edn_i.edn_ack  = 1'b0;
    vif.edn_i.edn_fips = 1'b1;
    vif.edn_i.edn_bus  = 32'hC0FF_EE00;
    // Representative flash seeds
    vif.flash_i.seeds[0] = 256'hA5A5_A5A5_1111_2222_3333_4444_5555_6666_7777_8888;
    vif.flash_i.seeds[1] = 256'h5A5A_5A5A_9999_AAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0001;

    // Enable interrupt, configure CONTROL_SHADOWED (advance), start
    wr(INTR_ENABLE_OFFSET, 32'h1);
    ctl_v = make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE);
    wr(CONTROL_SHADOWED_OFFSET, ctl_v);
    wr(CONTROL_SHADOWED_OFFSET, ctl_v);
    wr(START_OFFSET, 32'h1);

    // Serve EDN and KMAC handshakes while waiting for completion
    cnt  = 0;
    done = 1'b0;
    while (!done && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      vif.edn_i.edn_ack <= vif.edn_o.edn_req;
      vif.kmac_data_i.req_ready  <= 1'b1;
      vif.kmac_data_i.rsp_valid  <= vif.kmac_data_o.req_valid && vif.kmac_data_o.req_last;
      vif.kmac_data_i.rsp_finish <= vif.kmac_data_o.req_valid && vif.kmac_data_o.req_last;
      vif.kmac_data_i.digest_s0  <= {12{32'hDEAD_BEEF}};
      vif.kmac_data_i.digest_s1  <= {12{32'h1357_9BDF}};
      if (vif.intr_op_done_o) done = 1'b1;
      cnt++;
    end
    vif.kmac_data_i = '0;
    vif.edn_i.edn_ack = 1'b0;

    rd(OP_STATUS_OFFSET, op_v);
    rd(ERR_CODE_OFFSET, err_v);
    rd(FAULT_STATUS_OFFSET, flt_v);

    if (!done) begin
      ok = 1'b0;
      reason = "intr_op_done_o not asserted";
    end else if ((err_v & ERR_CODE_RESET_MASK) != 32'h0) begin
      ok = 1'b0;
      reason = "ERR_CODE nonzero";
    end else if ((flt_v & FAULT_STATUS_RESET_MASK) != 32'h0) begin
      ok = 1'b0;
      reason = "FAULT_STATUS nonzero";
    end else if ($isunknown(vif.tl_o.d_data) || $isunknown(vif.aes_key_o.valid)) begin
      ok = 1'b0;
      reason = "unknown outputs";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_008_intent_ai_data_path_flash_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_008_intent_ai_data_path_flash_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_008_intent_ai_data_path_flash_basic(pass_count, fail_count);
  endtask

endmodule

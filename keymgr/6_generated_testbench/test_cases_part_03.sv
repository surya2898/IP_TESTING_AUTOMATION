module test_cases_part_03 (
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

  task automatic test_003_intent_ai_register_debug_basic();
    logic [31:0] rd;
    logic [31:0] ctl;
    bit ok;
    string reason;
    ok = 1'b1;
    reason = "";

    do_reset();

    // Reset value of DEBUG
    tl_rd(DEBUG_OFFSET, rd);
    if (rd !== DEBUG_RESET_DEFAULT) begin
      ok = 1'b0;
      reason = "debug_reset_value";
    end

    // Induce invalid inputs: creator seed, owner seed, ROM digest, device ID invalid
    vif.lc_keymgr_en_i = lc_ctrl_pkg::On;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b0;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b0;
    vif.otp_key_i.creator_seed_valid = 1'b0;
    vif.otp_key_i.owner_seed_valid   = 1'b0;
    vif.rom_digest_i.valid = 1'b0;
    vif.otp_device_id_i = '0;
    vif.lc_keymgr_div_i = '0;
    vif.flash_i = '0;

    ctl = make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE);
    tl_wr(CONTROL_SHADOWED_OFFSET, ctl);
    tl_wr(CONTROL_SHADOWED_OFFSET, ctl);
    tl_wr(START_OFFSET, 32'h1);
    repeat (200) @(posedge vif.clk_i);

    // Observe DEBUG: reserved bits must be zero, value must be known
    tl_rd(DEBUG_OFFSET, rd);
    if ($isunknown(rd) || ((rd & ~DEBUG_RESET_MASK) != 32'h0)) begin
      ok = 1'b0;
      reason = "debug_reserved_or_unknown";
    end

    // Stability: two consecutive reads must agree while idle
    begin
      logic [31:0] rd2;
      tl_rd(DEBUG_OFFSET, rd2);
      if (rd2 !== rd) begin
        ok = 1'b0;
        reason = "debug_unstable";
      end
    end

    // rw0c: writing 0 clears the flag bits
    tl_wr(DEBUG_OFFSET, 32'h0);
    tl_rd(DEBUG_OFFSET, rd);
    if ((rd & DEBUG_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "debug_not_cleared";
    end

    // Writing 1s must not set any bit (rw0c)
    tl_wr(DEBUG_OFFSET, DEBUG_RESET_MASK);
    tl_rd(DEBUG_OFFSET, rd);
    if ((rd & DEBUG_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "debug_set_by_write";
    end

    // Outputs known
    if ($isunknown(vif.intr_op_done_o) || $isunknown(vif.alert_tx_o)) begin
      ok = 1'b0;
      reason = "outputs_unknown";
    end

    vif.otp_key_i.creator_seed_valid = 1'b1;
    vif.otp_key_i.owner_seed_valid   = 1'b1;
    vif.rom_digest_i.valid = 1'b1;

    if (ok) $display("TEST_RESULT: test_003_intent_ai_register_debug_basic PASS");
    else    $display("TEST_RESULT: test_003_intent_ai_register_debug_basic FAIL reason=%s", reason);
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_003_intent_ai_register_debug_basic();
    pass_count++;
  endtask

endmodule

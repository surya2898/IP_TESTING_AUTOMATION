module test_cases_part_01 (
  tb_if vif
);
  import tb_pkg::*;

  task automatic t_write(input logic [31:0] addr, input logic [31:0] data);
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

  task automatic t_read(input logic [31:0] addr, output logic [31:0] data);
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

  task automatic t_reset();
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

  task automatic test_001_intent_ai_register_cfg_regwen_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd, rd_before, rd_after;
    bit          failed;
    bit          done;
    int unsigned cnt;
    string       reason;
    failed = 1'b0;
    reason = "";
    t_reset();
    vif.lc_keymgr_en_i = lc_ctrl_pkg::On;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b1;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b1;
    vif.otp_key_i.creator_seed_valid = 1'b1;
    vif.otp_key_i.owner_seed_valid   = 1'b1;
    vif.rom_digest_i.valid = 1'b1;
    vif.rom_digest_i.data  = 256'h1;

    // Reset value and write attempt while idle (EN is read-only)
    t_read(CFG_REGWEN_OFFSET, rd);
    if ((rd & CFG_REGWEN_RESET_MASK) != CFG_REGWEN_RESET_DEFAULT) begin
      failed = 1'b1; reason = "reset_value_mismatch";
    end
    t_write(CFG_REGWEN_OFFSET, 32'h0);
    t_read(CFG_REGWEN_OFFSET, rd);
    if (rd[0] !== 1'b1 && !failed) begin
      failed = 1'b1; reason = "idle_write_changed_en";
    end
    if ((rd & ~CFG_REGWEN_RESET_MASK) != 32'h0 && !failed) begin
      failed = 1'b1; reason = "reserved_bits_nonzero";
    end

    // Start operation
    t_write(CONTROL_SHADOWED_OFFSET, make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE));
    t_write(CONTROL_SHADOWED_OFFSET, make_control(OP_ADVANCE, CDI_SEALING, DEST_NONE));
    t_write(START_OFFSET, 32'h1);
    t_read(CFG_REGWEN_OFFSET, rd_before);
    t_write(CFG_REGWEN_OFFSET, ~rd_before);
    t_read(CFG_REGWEN_OFFSET, rd_after);
    if (rd_after[0] !== rd_before[0] && !failed) begin
      failed = 1'b1; reason = "write_during_op_not_ignored";
    end

    // Wait for completion
    cnt  = 0;
    done = 1'b0;
    while (!done && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      done = vif.intr_op_done_o;
      cnt++;
    end
    if (done) begin
      t_read(CFG_REGWEN_OFFSET, rd);
      if (rd[0] !== 1'b1 && !failed) begin
        failed = 1'b1; reason = "en_not_restored_after_op";
      end
      t_write(CFG_REGWEN_OFFSET, 32'h1);
      t_read(CFG_REGWEN_OFFSET, rd);
      if (rd[0] !== 1'b1 && !failed) begin
        failed = 1'b1; reason = "post_op_readback_mismatch";
      end
      t_write(CFG_REGWEN_OFFSET, 32'h0);
      t_read(CFG_REGWEN_OFFSET, rd);
      if (rd[0] !== 1'b1 && !failed) begin
        failed = 1'b1; reason = "post_op_stability";
      end
    end

    if ($isunknown(vif.tl_o.d_error) && !failed) begin
      failed = 1'b1; reason = "unknown_tl_error";
    end

    if (failed) begin
      fail_count++;
      $display("TEST_RESULT: test_001_intent_ai_register_cfg_regwen_basic FAIL reason=%s", reason);
    end else begin
      pass_count++;
      $display("TEST_RESULT: test_001_intent_ai_register_cfg_regwen_basic PASS");
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_001_intent_ai_register_cfg_regwen_basic(pass_count, fail_count);
  endtask

endmodule

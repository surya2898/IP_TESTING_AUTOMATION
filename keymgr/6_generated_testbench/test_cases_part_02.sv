module test_cases_part_02 (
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

  task automatic test_002_intent_ai_register_control_shadowed_basic(
      inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd;
    logic [31:0] wr;
    int unsigned errs;
    string reason;
    errs   = 0;
    reason = "";

    // CFG_REGWEN must be enabled
    tl_rd(CFG_REGWEN_OFFSET, rd);
    if (rd[0] !== 1'b1) begin
      errs++;
      reason = "CFG_REGWEN_EN not set";
    end

    // Sweep OPERATION x CDI_SEL x DEST_SEL
    for (int op = 0; op <= 4; op++) begin
      for (int cdi = 0; cdi < 2; cdi++) begin
        for (int dst = 0; dst < 4; dst++) begin
          wr = make_control(op[2:0], cdi[0], dst[1:0]);
          // Shadowed register: two identical writes commit the value
          tl_wr(CONTROL_SHADOWED_OFFSET, wr);
          tl_wr(CONTROL_SHADOWED_OFFSET, wr);
          tl_rd(CONTROL_SHADOWED_OFFSET, rd);
          if (!masked_match(rd, wr, CONTROL_SHADOWED_RESET_MASK)) begin
            errs++;
            reason = "CONTROL_SHADOWED readback mismatch";
          end
          if ((rd & ~CONTROL_SHADOWED_RESET_MASK) !== 32'h0) begin
            errs++;
            reason = "CONTROL_SHADOWED reserved bits nonzero";
          end
          if (vif.intr_op_done_o !== 1'b0) begin
            errs++;
            reason = "unexpected intr_op_done_o without START";
          end
        end
      end
    end

    // Repeat for stability
    wr = make_control(OP_GENERATE_HW_OUTPUT, CDI_ATTESTATION, DEST_OTBN);
    for (int i = 0; i < 3; i++) begin
      tl_wr(CONTROL_SHADOWED_OFFSET, wr);
      tl_wr(CONTROL_SHADOWED_OFFSET, wr);
      tl_rd(CONTROL_SHADOWED_OFFSET, rd);
      if (!masked_match(rd, wr, CONTROL_SHADOWED_RESET_MASK)) begin
        errs++;
        reason = "unstable CONTROL_SHADOWED readback";
      end
    end

    // CFG_REGWEN still enabled (no operation started)
    tl_rd(CFG_REGWEN_OFFSET, rd);
    if (rd[0] !== 1'b1) begin
      errs++;
      reason = "CFG_REGWEN_EN cleared unexpectedly";
    end

    if (errs == 0) begin
      $display("TEST_RESULT: test_002_intent_ai_register_control_shadowed_basic PASS");
      pass_count++;
    end else begin
      $display("TEST_RESULT: test_002_intent_ai_register_control_shadowed_basic FAIL reason=%s", reason);
      fail_count++;
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_002_intent_ai_register_control_shadowed_basic(pass_count, fail_count);
  endtask

endmodule

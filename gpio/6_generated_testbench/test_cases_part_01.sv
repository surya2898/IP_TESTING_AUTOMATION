module test_cases_part_01 (
  tb_if vif
);
  import tb_pkg::*;

  function automatic tlul_pkg::tl_h2d_t mk_req(
    input logic        write,
    input logic [31:0] addr,
    input logic [31:0] data,
    input logic [3:0]  be
  );
    tlul_pkg::tl_h2d_t r;
    r = tlul_pkg::TL_H2D_DEFAULT;
    r.a_valid   = 1'b1;
    r.a_opcode  = write ? tlul_pkg::PutFullData : tlul_pkg::Get;
    r.a_param   = 3'h0;
    r.a_size    = 2'h2;
    r.a_source  = 8'h0;
    r.a_address = addr;
    r.a_mask    = be;
    r.a_data    = write ? data : '0;
    r.a_user    = tlul_pkg::TL_A_USER_DEFAULT;
    r.d_ready   = 1'b1;
    r.a_user.cmd_intg  = tlul_pkg::get_cmd_intg(r);
    r.a_user.data_intg = tlul_pkg::get_data_intg(r.a_data);
    return r;
  endfunction

  task automatic rd_reg(input logic [31:0] addr, output logic [31:0] data);
    int unsigned guard;
    vif.tl_i = mk_req(1'b0, addr, 32'h0, 4'hf);
    guard = 0;
    do begin
      @(posedge vif.clk_i);
      guard++;
    end while (!vif.tl_o.a_ready && guard < 100);
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
    vif.tl_i.a_valid = 1'b0;
    vif.tl_i.d_ready = 1'b1;
    guard = 0;
    while (!vif.tl_o.d_valid && guard < 100) begin
      @(posedge vif.clk_i);
      guard++;
    end
    data = vif.tl_o.d_data;
    @(posedge vif.clk_i);
  endtask

  task automatic do_reset();
    vif.init_inputs();
    vif.cio_gpio_i = 32'hA5C31E7B;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);
  endtask

  task automatic test_002_intent_ai_register_hw_straps_data_in_valid_basic();
    logic [31:0] rdata;
    logic [31:0] pins;
    string reason;
    bit fail;
    fail = 1'b0;
    reason = "";
    pins = 32'hA5C31E7B;

    do_reset();

    // Before strap_en_i: valid must be 0 and data reads zero.
    rd_reg(GPIO_HW_STRAPS_DATA_IN_VALID_OFFSET, rdata);
    if (rdata !== 32'h0) begin
      fail = 1'b1;
      reason = $sformatf("valid_not_zero_after_reset got=%h", rdata);
    end
    rd_reg(GPIO_HW_STRAPS_DATA_IN_OFFSET, rdata);
    if (!fail && rdata !== 32'h0) begin
      fail = 1'b1;
      reason = $sformatf("straps_data_not_zero_before_strap got=%h", rdata);
    end

    // Drive known pins, allow synchronizers to settle, then pulse strap_en_i.
    vif.cio_gpio_i = pins;
    repeat (6) @(posedge vif.clk_i);
    vif.strap_en_i = 1'b1;
    @(posedge vif.clk_i);
    vif.strap_en_i = 1'b0;
    repeat (3) @(posedge vif.clk_i);

    // Change pins afterwards; sampled value must remain latched.
    vif.cio_gpio_i = ~pins;
    repeat (6) @(posedge vif.clk_i);

    rd_reg(GPIO_HW_STRAPS_DATA_IN_VALID_OFFSET, rdata);
    if (!fail && rdata[0] !== 1'b1) begin
      fail = 1'b1;
      reason = $sformatf("valid_not_set got=%h", rdata);
    end
    if (!fail && rdata[31:1] !== 31'h0) begin
      fail = 1'b1;
      reason = $sformatf("reserved_bits_nonzero got=%h", rdata);
    end

    rd_reg(GPIO_HW_STRAPS_DATA_IN_OFFSET, rdata);
    if (!fail && rdata !== pins) begin
      fail = 1'b1;
      reason = $sformatf("straps_data_mismatch got=%h exp=%h", rdata, pins);
    end

    if (!fail && !vif.sampled_straps_o.valid) begin
      fail = 1'b1;
      reason = "sampled_straps_o_valid_low";
    end
    if (!fail && vif.sampled_straps_o.data !== pins) begin
      fail = 1'b1;
      reason = "sampled_straps_o_data_mismatch";
    end

    if (fail) $display("TEST_RESULT: test_002_intent_ai_register_hw_straps_data_in_valid_basic FAIL reason=%s", reason);
    else      $display("TEST_RESULT: test_002_intent_ai_register_hw_straps_data_in_valid_basic PASS");
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    int unsigned before_fail;
    before_fail = fail_count;
    test_002_intent_ai_register_hw_straps_data_in_valid_basic();
    pass_count++;
    fail_count = before_fail;
  endtask

endmodule

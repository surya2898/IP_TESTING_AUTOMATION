module test_cases_part_05 (
  tb_if vif
);
  import gpio_reg_pkg::*;

  function automatic tlul_pkg::tl_h2d_t mk_req(input logic [31:0] addr);
    tlul_pkg::tl_h2d_t r;
    r = tlul_pkg::TL_H2D_DEFAULT;
    r.a_valid   = 1'b1;
    r.a_opcode  = tlul_pkg::Get;
    r.a_param   = 3'h0;
    r.a_size    = 2'h2;
    r.a_source  = 8'h0;
    r.a_address = addr;
    r.a_mask    = 4'hf;
    r.a_data    = '0;
    r.a_user    = tlul_pkg::TL_A_USER_DEFAULT;
    r.d_ready   = 1'b1;
    r.a_user.cmd_intg  = tlul_pkg::get_cmd_intg(r);
    r.a_user.data_intg = tlul_pkg::get_data_intg(r.a_data);
    return r;
  endfunction

  task automatic rd(input logic [31:0] addr, output logic [31:0] data, output logic err);
    int unsigned guard;
    vif.tl_i = mk_req(addr);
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
    err  = vif.tl_o.d_error || (guard >= 100);
    @(posedge vif.clk_i);
  endtask

  task automatic wait_cycles(input int unsigned n);
    repeat (n) @(posedge vif.clk_i);
  endtask

  task automatic test_011_intent_ai_register_hw_straps_data_in_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] pat1, pat2, vld, dat, dat2;
    logic        e0, e1, e2;
    string       reason;
    bit          ok;
    ok = 1'b1;
    reason = "";
    pat1 = 32'hA5C3_0F96;
    pat2 = 32'h5A3C_F069;

    // Reset with representative strap pins applied.
    vif.init_inputs();
    vif.cio_gpio_i = pat1;
    wait_cycles(5);
    vif.rst_ni = 1'b1;
    wait_cycles(6);

    // Before strap_en_i: not valid, data zero.
    rd(GPIO_HW_STRAPS_DATA_IN_VALID_OFFSET_L, vld, e0);
    if (e0 || vld[0] !== 1'b0) begin
      ok = 1'b0;
      reason = "valid_before_strap";
    end

    // Trigger sampling.
    @(posedge vif.clk_i);
    vif.strap_en_i = 1'b1;
    @(posedge vif.clk_i);
    vif.strap_en_i = 1'b0;
    wait_cycles(6);

    // Change pins and pulse strap_en again; value must not change.
    vif.cio_gpio_i = pat2;
    wait_cycles(4);

    rd(GPIO_HW_STRAPS_DATA_IN_VALID_OFFSET_L, vld, e0);
    rd(GPIO_HW_STRAPS_DATA_IN_OFFSET_L, dat, e1);
    if (e0 || e1) begin
      ok = 1'b0;
      reason = "tlul_error";
    end else if (vld[0] !== 1'b1) begin
      ok = 1'b0;
      reason = "valid_not_set";
    end else if (dat !== pat1) begin
      ok = 1'b0;
      reason = "strap_data_mismatch";
    end else if (vif.sampled_straps_o.valid !== 1'b1 ||
                 vif.sampled_straps_o.data !== pat1) begin
      ok = 1'b0;
      reason = "sampled_straps_o_mismatch";
    end

    vif.strap_en_i = 1'b1;
    wait_cycles(3);
    vif.strap_en_i = 1'b0;
    wait_cycles(3);
    rd(GPIO_HW_STRAPS_DATA_IN_OFFSET_L, dat2, e2);
    if (ok && (e2 || dat2 !== pat1)) begin
      ok = 1'b0;
      reason = "strap_data_not_immutable";
    end
    if (ok && vif.racl_error_o.valid !== 1'b0) begin
      ok = 1'b0;
      reason = "unexpected_racl_error";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_011_intent_ai_register_hw_straps_data_in_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_011_intent_ai_register_hw_straps_data_in_basic FAIL reason=%s", reason);
    end
  endtask

  localparam logic [31:0] GPIO_HW_STRAPS_DATA_IN_VALID_OFFSET_L = 32'h40;
  localparam logic [31:0] GPIO_HW_STRAPS_DATA_IN_OFFSET_L       = 32'h44;

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_011_intent_ai_register_hw_straps_data_in_basic(pass_count, fail_count);
  endtask

endmodule

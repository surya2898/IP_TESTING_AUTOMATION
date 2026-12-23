module test_cases_part_03 (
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

  task automatic do_reset();
    vif.rst_ni     = 1'b0;
    vif.strap_en_i = 1'b0;
    vif.cio_gpio_i = '0;
    vif.tl_i       = tlul_pkg::TL_H2D_DEFAULT;
    vif.tl_i.a_valid = 1'b0;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (5) @(posedge vif.clk_i);
  endtask

  task automatic rd_reg(input logic [31:0] addr, output logic [31:0] data,
                        output logic err);
    int unsigned guard;
    vif.tl_i = mk_req(1'b0, addr, 32'h0, 4'hf);
    guard = 0;
    do begin
      @(posedge vif.clk_i);
      guard++;
    end while (!vif.tl_o.a_ready && guard < 100);
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
    vif.tl_i.a_valid = 1'b0;
    guard = 0;
    while (!vif.tl_o.d_valid && guard < 100) begin
      @(posedge vif.clk_i);
      guard++;
    end
    err  = (guard >= 100) || vif.tl_o.d_error;
    data = vif.tl_o.d_data;
    @(posedge vif.clk_i);
  endtask

  task automatic test_008_intent_ai_register_data_in_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rdata;
    logic        err;
    logic [31:0] pats [6];
    string       reason;
    bit          ok;
    ok = 1'b1;
    reason = "";
    pats[0] = 32'hFFFFFFFF;
    pats[1] = 32'hA5A5A5A5;
    pats[2] = 32'h5A5A5A5A;
    pats[3] = 32'h00000001;
    pats[4] = 32'h80000000;
    pats[5] = 32'h12345678;

    do_reset();
    rd_reg(GPIO_DATA_IN_OFFSET, rdata, err);
    if (err) begin
      ok = 1'b0;
      reason = "reset_read_error";
    end else if (rdata !== GPIO_DATA_IN_RESET_DEFAULT) begin
      ok = 1'b0;
      reason = "reset_value_mismatch";
    end

    for (int i = 0; i < 6; i++) begin
      vif.cio_gpio_i = pats[i];
      repeat (6) @(posedge vif.clk_i);
      rd_reg(GPIO_DATA_IN_OFFSET, rdata, err);
      if (err) begin
        if (ok) reason = "read_error";
        ok = 1'b0;
      end else if (rdata !== pats[i]) begin
        if (ok) reason = "data_in_mismatch";
        ok = 1'b0;
      end
    end

    // Straps remain invalid when strap_en_i is never asserted.
    rd_reg(GPIO_HW_STRAPS_DATA_IN_VALID_OFFSET, rdata, err);
    if (err || rdata[0] !== 1'b0) begin
      if (ok) reason = "strap_valid_unexpected";
      ok = 1'b0;
    end

    vif.cio_gpio_i = '0;
    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_008_intent_ai_register_data_in_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_008_intent_ai_register_data_in_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_008_intent_ai_register_data_in_basic(pass_count, fail_count);
  endtask

endmodule

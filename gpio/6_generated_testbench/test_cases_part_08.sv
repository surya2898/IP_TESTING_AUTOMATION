module test_cases_part_08 (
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

  task automatic bus_xfer(input logic write, input logic [31:0] addr,
                          input logic [31:0] wdata, output logic [31:0] rdata);
    int unsigned guard;
    vif.tl_i = mk_req(write, addr, wdata, 4'hf);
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
    rdata = vif.tl_o.d_data;
    @(posedge vif.clk_i);
  endtask

  task automatic bus_wr(input logic [31:0] addr, input logic [31:0] data);
    logic [31:0] dummy;
    bus_xfer(1'b1, addr, data, dummy);
  endtask

  task automatic bus_rd(input logic [31:0] addr, output logic [31:0] data);
    bus_xfer(1'b0, addr, 32'h0, data);
  endtask

  task automatic do_reset();
    vif.init_inputs();
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);
  endtask

  task automatic test_014_intent_ai_register_masked_out_lower_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    int unsigned errs;
    string reason;
    logic [31:0] rd;
    logic [31:0] exp_out;
    logic [31:0] wv;
    logic [31:0] vals [4];
    int i;

    errs   = 0;
    reason = "";
    do_reset();
    vif.strap_en_i = 1'b0;
    exp_out = 32'h0;

    // Seed upper half through DIRECT_OUT, lower half zero.
    bus_wr(GPIO_DIRECT_OUT_OFFSET, 32'h1234_0000);
    exp_out = 32'h1234_0000;
    bus_rd(GPIO_MASKED_OUT_LOWER_OFFSET, rd);
    if (rd !== {16'h0, exp_out[15:0]}) begin
      errs++; reason = "initial_readback";
    end

    vals[0] = 32'hFFFF_A5A5;
    vals[1] = 32'h00FF_0F0F;
    vals[2] = 32'h0000_FFFF;
    vals[3] = 32'hF00F_5AC3;
    for (i = 0; i < 4; i++) begin
      wv = vals[i];
      bus_wr(GPIO_MASKED_OUT_LOWER_OFFSET, wv);
      exp_out[15:0] = (exp_out[15:0] & ~wv[31:16]) | (wv[15:0] & wv[31:16]);
      bus_rd(GPIO_MASKED_OUT_LOWER_OFFSET, rd);
      if (rd !== {16'h0, exp_out[15:0]}) begin
        errs++; reason = "masked_lower_readback";
      end
      bus_rd(GPIO_DIRECT_OUT_OFFSET, rd);
      if (rd !== exp_out) begin
        errs++; reason = "direct_out_mismatch";
      end
      repeat (2) @(posedge vif.clk_i);
      if (vif.cio_gpio_o !== exp_out) begin
        errs++; reason = "cio_gpio_o_mismatch";
      end
      if (vif.racl_error_o.valid !== 1'b0) begin
        errs++; reason = "unexpected_racl_error";
      end
    end

    // Drive inputs; output data must be unaffected.
    vif.cio_gpio_i = 32'hDEAD_BEEF;
    repeat (4) @(posedge vif.clk_i);
    bus_rd(GPIO_MASKED_OUT_LOWER_OFFSET, rd);
    if (rd !== {16'h0, exp_out[15:0]}) begin
      errs++; reason = "readback_after_input";
    end
    if (vif.cio_gpio_o !== exp_out) begin
      errs++; reason = "pin_after_input";
    end
    if (vif.tl_o.d_error !== 1'b0) begin
      errs++; reason = "tl_error";
    end
    vif.cio_gpio_i = 32'h0;

    if (errs == 0) begin
      $display("TEST_RESULT: test_014_intent_ai_register_masked_out_lower_basic PASS");
      pass_count++;
    end else begin
      $display("TEST_RESULT: test_014_intent_ai_register_masked_out_lower_basic FAIL reason=%s", reason);
      fail_count++;
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_014_intent_ai_register_masked_out_lower_basic(pass_count, fail_count);
  endtask

endmodule

module test_cases_part_04 (
  tb_if tb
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
                          input logic [31:0] wdata, output logic [31:0] rdata,
                          output logic err);
    int unsigned guard;
    tb.tl_i = mk_req(write, addr, wdata, 4'hf);
    guard = 0;
    do begin
      @(posedge tb.clk_i);
      guard++;
    end while (!tb.tl_o.a_ready && guard < 100);
    tb.tl_i = tlul_pkg::TL_H2D_DEFAULT;
    tb.tl_i.a_valid = 1'b0;
    tb.tl_i.d_ready = 1'b1;
    guard = 0;
    while (!tb.tl_o.d_valid && guard < 100) begin
      @(posedge tb.clk_i);
      guard++;
    end
    rdata = tb.tl_o.d_data;
    err   = tb.tl_o.d_error || (guard >= 100);
    @(posedge tb.clk_i);
  endtask

  task automatic do_reset();
    tb.init_inputs();
    repeat (5) @(posedge tb.clk_i);
    tb.rst_ni = 1'b1;
    repeat (5) @(posedge tb.clk_i);
  endtask

  task automatic test_010_intent_ai_register_direct_out_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd;
    logic        err;
    logic        bad;
    string       reason;
    logic [31:0] vals [6];
    bad    = 1'b0;
    reason = "";
    vals[0] = 32'hFFFFFFFF;
    vals[1] = 32'hA5A5A5A5;
    vals[2] = 32'h5A5A5A5A;
    vals[3] = 32'h00000001;
    vals[4] = 32'h80000000;
    vals[5] = 32'h00000000;

    do_reset();
    tb.strap_en_i = 1'b0;
    tb.racl_policies_i = '1;

    // Reset value check
    bus_xfer(1'b0, GPIO_DIRECT_OUT_OFFSET, 32'h0, rd, err);
    if (err || rd !== GPIO_DIRECT_OUT_RESET_DEFAULT) begin
      bad = 1'b1;
      reason = "reset_value";
    end
    if (tb.cio_gpio_o !== 32'h0) begin
      bad = 1'b1;
      reason = "reset_pin_out";
    end

    for (int i = 0; i < 6; i++) begin
      bus_xfer(1'b1, GPIO_DIRECT_OUT_OFFSET, vals[i], rd, err);
      if (err) begin
        bad = 1'b1;
        reason = "write_error";
      end
      repeat (3) @(posedge tb.clk_i);
      bus_xfer(1'b0, GPIO_DIRECT_OUT_OFFSET, 32'h0, rd, err);
      if (err || rd !== vals[i]) begin
        bad = 1'b1;
        reason = "readback_mismatch";
      end
      if (tb.cio_gpio_o !== vals[i]) begin
        bad = 1'b1;
        reason = "cio_gpio_o_mismatch";
      end
      if (tb.cio_gpio_en_o !== 32'h0) begin
        bad = 1'b1;
        reason = "unexpected_oe";
      end
      if (tb.racl_error_o.valid !== 1'b0) begin
        bad = 1'b1;
        reason = "racl_error";
      end
      if (tb.intr_gpio_o !== 32'h0) begin
        bad = 1'b1;
        reason = "unexpected_intr";
      end
    end

    if (bad) begin
      fail_count++;
      $display("TEST_RESULT: test_010_intent_ai_register_direct_out_basic FAIL reason=%s", reason);
    end else begin
      pass_count++;
      $display("TEST_RESULT: test_010_intent_ai_register_direct_out_basic PASS");
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_010_intent_ai_register_direct_out_basic(pass_count, fail_count);
  endtask

endmodule

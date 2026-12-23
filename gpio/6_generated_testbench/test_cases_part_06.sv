module test_cases_part_06 (
  tb_if tb
);

  string fail_reason;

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
    tb.init_inputs();
    repeat (5) @(posedge tb.clk_i);
    tb.rst_ni = 1'b1;
    repeat (5) @(posedge tb.clk_i);
  endtask

  task automatic bus_write(input logic [31:0] addr, input logic [31:0] data);
    int unsigned guard;
    tb.tl_i = mk_req(1'b1, addr, data, 4'hf);
    guard = 0;
    do begin
      @(posedge tb.clk_i);
      guard++;
    end while (!tb.tl_o.a_ready && guard < 100);
    tb.tl_i = tlul_pkg::TL_H2D_DEFAULT;
    tb.tl_i.a_valid = 1'b0;
    guard = 0;
    while (!tb.tl_o.d_valid && guard < 100) begin
      @(posedge tb.clk_i);
      guard++;
    end
    @(posedge tb.clk_i);
  endtask

  task automatic bus_read(input logic [31:0] addr, output logic [31:0] data);
    int unsigned guard;
    tb.tl_i = mk_req(1'b0, addr, 32'h0, 4'hf);
    guard = 0;
    do begin
      @(posedge tb.clk_i);
      guard++;
    end while (!tb.tl_o.a_ready && guard < 100);
    tb.tl_i = tlul_pkg::TL_H2D_DEFAULT;
    tb.tl_i.a_valid = 1'b0;
    guard = 0;
    while (!tb.tl_o.d_valid && guard < 100) begin
      @(posedge tb.clk_i);
      guard++;
    end
    data = tb.tl_o.d_data;
    @(posedge tb.clk_i);
  endtask

  task automatic chk_oe_lower(input logic [15:0] expv, input string tag);
    logic [31:0] rdata;
    bus_read(tb_pkg::GPIO_MASKED_OE_LOWER_OFFSET, rdata);
    if (rdata[31:16] !== 16'h0 && fail_reason == "")
      fail_reason = {tag, " upper bits nonzero on readback"};
    if (rdata[15:0] !== expv && fail_reason == "")
      fail_reason = {tag, " readback mismatch"};
    if (tb.cio_gpio_en_o[15:0] !== expv && fail_reason == "")
      fail_reason = {tag, " cio_gpio_en_o mismatch"};
  endtask

  task automatic test_012_intent_ai_register_masked_oe_lower_basic(
    inout int unsigned pass_count,
    inout int unsigned fail_count
  );
    logic [31:0] rdata;
    fail_reason = "";
    do_reset();
    tb.strap_en_i = 1'b0;

    // Reset value check
    chk_oe_lower(16'h0000, "reset");

    // Masked write: mask low byte, data A5
    bus_write(tb_pkg::GPIO_MASKED_OE_LOWER_OFFSET, 32'h00FF_00A5);
    chk_oe_lower(16'h00A5, "first");

    // Mask zero: no change expected
    bus_write(tb_pkg::GPIO_MASKED_OE_LOWER_OFFSET, 32'h0000_FFFF);
    chk_oe_lower(16'h00A5, "nomask");

    // Partial mask on upper nibble of lower half
    bus_write(tb_pkg::GPIO_MASKED_OE_LOWER_OFFSET, 32'hF000_5000);
    chk_oe_lower(16'h50A5, "third");

    // Clear some bits with mask
    bus_write(tb_pkg::GPIO_MASKED_OE_LOWER_OFFSET, 32'h000F_0000);
    chk_oe_lower(16'h50A0, "clear");

    // Upper half of OE must be unaffected
    if (tb.cio_gpio_en_o[31:16] !== 16'h0 && fail_reason == "")
      fail_reason = "upper OE bits changed";

    // Check no unexpected interrupts or RACL errors
    if (tb.intr_gpio_o !== 32'h0 && fail_reason == "")
      fail_reason = "unexpected interrupt";
    if (tb.racl_error_o.valid !== 1'b0 && fail_reason == "")
      fail_reason = "unexpected racl error";
    bus_read(tb_pkg::GPIO_DIRECT_OE_OFFSET, rdata);
    if (rdata !== 32'h0000_50A0 && fail_reason == "")
      fail_reason = "DIRECT_OE inconsistent with masked writes";

    if (fail_reason == "") begin
      pass_count++;
      $display("TEST_RESULT: test_012_intent_ai_register_masked_oe_lower_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_012_intent_ai_register_masked_oe_lower_basic FAIL reason=%s",
               fail_reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_012_intent_ai_register_masked_oe_lower_basic(pass_count, fail_count);
  endtask

endmodule

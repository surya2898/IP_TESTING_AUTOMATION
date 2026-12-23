module test_cases_part_07 (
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

  task automatic do_reset();
    vif.init_inputs();
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (5) @(posedge vif.clk_i);
  endtask

  task automatic test_013_intent_ai_register_masked_oe_upper_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] vecs [6];
    logic [31:0] rd;
    logic [31:0] dummy;
    logic [15:0] exp_hi;
    logic [15:0] m;
    logic [15:0] d;
    bit          failed;
    string       reason;

    failed = 1'b0;
    reason = "";
    vecs[0] = 32'hFFFF_FFFF;
    vecs[1] = 32'h0000_0000;
    vecs[2] = 32'h0F0F_0A05;
    vecs[3] = 32'hFFFF_0000;
    vecs[4] = 32'h00F0_FFFF;
    vecs[5] = 32'hAAAA_5555;

    do_reset();
    exp_hi = 16'h0;
    vif.strap_en_i = 1'b0;

    // Reset value check
    bus_xfer(1'b0, GPIO_MASKED_OE_UPPER_OFFSET, 32'h0, rd);
    if (rd !== 32'h0) begin
      failed = 1'b1;
      reason = "reset_value";
    end

    for (int i = 0; i < 6; i++) begin
      m = vecs[i][31:16];
      d = vecs[i][15:0];
      exp_hi = (exp_hi & ~m) | (d & m);
      bus_xfer(1'b1, GPIO_MASKED_OE_UPPER_OFFSET, vecs[i], dummy);
      repeat (2) @(posedge vif.clk_i);
      bus_xfer(1'b0, GPIO_MASKED_OE_UPPER_OFFSET, 32'h0, rd);
      if (rd !== {16'h0, exp_hi}) begin
        failed = 1'b1;
        reason = "readback_mismatch";
      end
      if (vif.cio_gpio_en_o[31:16] !== exp_hi) begin
        failed = 1'b1;
        reason = "oe_upper_mismatch";
      end
      if (vif.cio_gpio_en_o[15:0] !== 16'h0) begin
        failed = 1'b1;
        reason = "oe_lower_changed";
      end
      vif.cio_gpio_i = {16'(i * 16'h1111), 16'(~i)};
      repeat (3) @(posedge vif.clk_i);
      if (vif.cio_gpio_en_o[31:16] !== exp_hi) begin
        failed = 1'b1;
        reason = "oe_changed_by_input";
      end
      if (vif.racl_error_o.valid !== 1'b0) begin
        failed = 1'b1;
        reason = "racl_error";
      end
      if (vif.tl_o.d_error !== 1'b0) begin
        failed = 1'b1;
        reason = "tl_error";
      end
      if (|vif.intr_gpio_o) begin
        failed = 1'b1;
        reason = "unexpected_intr";
      end
    end

    if (failed) begin
      fail_count++;
      $display("TEST_RESULT: test_013_intent_ai_register_masked_oe_upper_basic FAIL reason=%s", reason);
    end else begin
      pass_count++;
      $display("TEST_RESULT: test_013_intent_ai_register_masked_oe_upper_basic PASS");
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_013_intent_ai_register_masked_oe_upper_basic(pass_count, fail_count);
  endtask

endmodule

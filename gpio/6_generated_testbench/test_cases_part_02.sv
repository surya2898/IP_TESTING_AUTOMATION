module test_cases_part_02 (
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

  task automatic t_wr(input logic [31:0] addr, input logic [31:0] data);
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

  task automatic t_rd(input logic [31:0] addr, output logic [31:0] data);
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

  task automatic test_003_intent_ai_register_intr_ctrl_en_falling_basic(
    inout int unsigned pass_count,
    inout int unsigned fail_count
  );
    logic [31:0] rd;
    string       reason;
    bit          ok;
    ok     = 1'b1;
    reason = "";

    // Reset and setup
    tb.rst_ni      = 1'b0;
    tb.strap_en_i  = 1'b0;
    tb.cio_gpio_i  = 32'hFFFF_FFFF;
    tb.tl_i        = '0;
    tb.tl_i.a_opcode = tlul_pkg::Get;
    tb.tl_i.d_ready  = 1'b1;
    repeat (5) @(posedge tb.clk_i);
    tb.rst_ni = 1'b1;
    repeat (8) @(posedge tb.clk_i);

    // Clear any stale state, then configure
    t_wr(GPIO_INTR_STATE_OFFSET, 32'hFFFF_FFFF);
    t_wr(GPIO_INTR_ENABLE_OFFSET, 32'h0000_000F);
    t_rd(GPIO_INTR_ENABLE_OFFSET, rd);
    if (rd !== 32'h0000_000F) begin
      ok = 1'b0;
      reason = "intr_enable_readback";
    end
    t_wr(GPIO_INTR_CTRL_EN_FALLING_OFFSET, 32'h0000_000F);
    t_rd(GPIO_INTR_CTRL_EN_FALLING_OFFSET, rd);
    if (rd !== 32'h0000_000F) begin
      ok = 1'b0;
      reason = "en_falling_readback";
    end

    // No interrupt yet
    t_rd(GPIO_INTR_STATE_OFFSET, rd);
    if (rd !== 32'h0 || tb.intr_gpio_o !== 32'h0) begin
      ok = 1'b0;
      reason = "unexpected_intr_before_edge";
    end

    // Falling edge on pins 3:0 and on pin 8 (not enabled)
    tb.cio_gpio_i = 32'hFFFF_FEF0;
    repeat (8) @(posedge tb.clk_i);
    if (tb.intr_gpio_o !== 32'h0000_000F) begin
      ok = 1'b0;
      reason = "intr_gpio_o_mismatch";
    end
    t_rd(GPIO_INTR_STATE_OFFSET, rd);
    if (rd[3:0] !== 4'hF) begin
      ok = 1'b0;
      reason = "intr_state_not_set";
    end
    if (rd[8] !== 1'b0) begin
      ok = 1'b0;
      reason = "unexpected_state_bit8";
    end

    // Clear rw1c; pins remain low so no re-trigger on falling edge
    t_wr(GPIO_INTR_STATE_OFFSET, 32'h0000_000F);
    repeat (4) @(posedge tb.clk_i);
    t_rd(GPIO_INTR_STATE_OFFSET, rd);
    if (rd[3:0] !== 4'h0 || tb.intr_gpio_o[3:0] !== 4'h0) begin
      ok = 1'b0;
      reason = "intr_state_not_cleared";
    end

    // Rising edge must not trigger when only falling enabled
    tb.cio_gpio_i = 32'hFFFF_FFFF;
    repeat (8) @(posedge tb.clk_i);
    t_rd(GPIO_INTR_STATE_OFFSET, rd);
    if (rd[3:0] !== 4'h0) begin
      ok = 1'b0;
      reason = "rising_edge_triggered";
    end

    if (tb.racl_error_o.valid !== 1'b0) begin
      ok = 1'b0;
      reason = "racl_error";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_003_intent_ai_register_intr_ctrl_en_falling_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_003_intent_ai_register_intr_ctrl_en_falling_basic FAIL reason=%s",
               reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_003_intent_ai_register_intr_ctrl_en_falling_basic(pass_count, fail_count);
  endtask

endmodule

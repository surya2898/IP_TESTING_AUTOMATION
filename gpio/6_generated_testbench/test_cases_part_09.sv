module test_cases_part_09 (
  input logic clk_i,
  input logic rst_ni,
  input logic strap_en_i,
  input tlul_pkg::tl_d2h_t tl_o,
  input logic [31:0] intr_gpio_o,
  input logic [31:0] cio_gpio_o,
  input logic [31:0] cio_gpio_en_o,
  input top_racl_pkg::racl_error_log_t racl_error_o
);

  tlul_pkg::tl_h2d_t tl_req;
  logic [31:0] exp_out;

  initial begin
    tl_req = tlul_pkg::TL_H2D_DEFAULT;
    tl_req.a_valid = 1'b0;
  end

  function automatic tlul_pkg::tl_h2d_t mk_req(
    input logic write,
    input logic [31:0] addr,
    input logic [31:0] data,
    input logic [3:0] be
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
                          output logic ok);
    int unsigned guard;
    tl_req = mk_req(write, addr, wdata, 4'hf);
    guard = 0;
    do begin
      @(posedge clk_i);
      guard++;
    end while (!tl_o.a_ready && guard < 100);
    tl_req = tlul_pkg::TL_H2D_DEFAULT;
    tl_req.a_valid = 1'b0;
    guard = 0;
    while (!tl_o.d_valid && guard < 100) begin
      @(posedge clk_i);
      guard++;
    end
    ok = tl_o.d_valid && !tl_o.d_error;
    rdata = tl_o.d_data;
    @(posedge clk_i);
  endtask

  function automatic logic [31:0] upd(input logic [31:0] cur, input logic [31:0] w);
    logic [15:0] n;
    n = (cur[31:16] & ~w[31:16]) | (w[15:0] & w[31:16]);
    return {n, cur[15:0]};
  endfunction

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_015_intent_ai_register_masked_out_upper_basic(pass_count, fail_count);
  endtask

  task automatic test_015_intent_ai_register_masked_out_upper_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd;
    logic ok;
    logic bad;
    logic [31:0] vals [5];
    string reason;
    bad = 1'b0;
    reason = "";
    vals[0] = 32'hFFFF_A5A5;
    vals[1] = 32'h0F0F_FFFF;
    vals[2] = 32'hFFFF_0000;
    vals[3] = 32'h00FF_1234;
    vals[4] = 32'hF000_FFFF;
    // Clear DIRECT_OUT first
    bus_xfer(1'b1, 32'h14, 32'h0, rd, ok);
    if (!ok) begin bad = 1'b1; reason = "direct_out_write_err"; end
    exp_out = 32'h0;
    for (int i = 0; i < 5; i++) begin
      bus_xfer(1'b1, 32'h1c, vals[i], rd, ok);
      if (!ok && !bad) begin bad = 1'b1; reason = "write_err"; end
      exp_out = upd(exp_out, vals[i]);
      bus_xfer(1'b0, 32'h1c, 32'h0, rd, ok);
      if (!ok && !bad) begin bad = 1'b1; reason = "read_err"; end
      if (rd !== {16'h0, exp_out[31:16]} && !bad) begin
        bad = 1'b1; reason = "masked_upper_readback_mismatch";
      end
      bus_xfer(1'b0, 32'h14, 32'h0, rd, ok);
      if (rd !== exp_out && !bad) begin
        bad = 1'b1; reason = "direct_out_mismatch";
      end
      if (racl_error_o.valid && !bad) begin
        bad = 1'b1; reason = "unexpected_racl_error";
      end
    end
    if (bad) begin
      fail_count++;
      $display("TEST_RESULT: test_015_intent_ai_register_masked_out_upper_basic FAIL reason=%s", reason);
    end else begin
      pass_count++;
      $display("TEST_RESULT: test_015_intent_ai_register_masked_out_upper_basic PASS");
    end
  endtask

  logic unused_p9;
  assign unused_p9 = rst_ni ^ strap_en_i ^ (^intr_gpio_o) ^ (^cio_gpio_o) ^ (^cio_gpio_en_o);

endmodule

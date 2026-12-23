module test_cases_part_11 (
  tb_if vif
);

  task automatic tl_xfer(input logic write, input logic [31:0] addr,
                         input logic [31:0] wdata, output logic [31:0] rdata,
                         output logic err);
    tlul_pkg::tl_h2d_t req;
    int unsigned guard;
    req = tlul_pkg::TL_H2D_DEFAULT;
    req.a_valid   = 1'b1;
    req.a_opcode  = write ? tlul_pkg::PutFullData : tlul_pkg::Get;
    req.a_param   = 3'h0;
    req.a_size    = 2'd2;
    req.a_source  = 8'h0;
    req.a_address = addr;
    req.a_mask    = 4'hf;
    req.a_data    = write ? wdata : 32'h0;
    req.d_ready   = 1'b1;
    req.a_user.cmd_intg  = tlul_pkg::get_cmd_intg(req);
    req.a_user.data_intg = tlul_pkg::get_data_intg(req.a_data);
    vif.tl_i = req;
    @(posedge vif.clk_i);
    guard = 0;
    while (!vif.tl_o.a_ready && guard < 1000) begin
      @(posedge vif.clk_i);
      guard++;
    end
    vif.tl_i.a_valid = 1'b0;
    guard = 0;
    while (!vif.tl_o.d_valid && guard < 1000) begin
      @(posedge vif.clk_i);
      guard++;
    end
    rdata = vif.tl_o.d_data;
    err   = vif.tl_o.d_error;
    @(posedge vif.clk_i);
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
  endtask

  task automatic send_byte(input logic [7:0] data, input int unsigned cpb);
    vif.cio_rx_i = 1'b0;
    repeat (cpb) @(posedge vif.clk_i);
    for (int i = 0; i < 8; i++) begin
      vif.cio_rx_i = data[i];
      repeat (cpb) @(posedge vif.clk_i);
    end
    vif.cio_rx_i = 1'b1;
    repeat (2 * cpb) @(posedge vif.clk_i);
  endtask

  task automatic test_011_intent_ai_register_rdata_basic(inout int unsigned pass_count,
                                                         inout int unsigned fail_count);
    logic [31:0] rd;
    logic        err;
    logic        ok;
    string       reason;
    logic [7:0]  vals [3];
    int unsigned polls;
    ok = 1'b1;
    reason = "";
    vals[0] = 8'hA5;
    vals[1] = 8'h3C;
    vals[2] = 8'hFF;

    // Reset
    vif.rst_ni   = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i     = tlul_pkg::TL_H2D_DEFAULT;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);

    // RDATA at reset reads zero
    tl_xfer(1'b0, tb_pkg::UART_RDATA_OFFSET, 32'h0, rd, err);
    if (rd[31:0] !== 32'h0 || err) begin
      ok = 1'b0;
      reason = "rdata_reset_nonzero";
    end

    // Enable RX, NCO=0x8000 (32 clocks per bit)
    tl_xfer(1'b1, tb_pkg::UART_CTRL_OFFSET, 32'h8000_0002, rd, err);
    if (err) begin
      ok = 1'b0;
      reason = "ctrl_write_error";
    end
    repeat (10) @(posedge vif.clk_i);

    for (int k = 0; k < 3; k++) begin
      send_byte(vals[k], 32);
      polls = 0;
      rd = 32'h0;
      while (polls < 20) begin
        tl_xfer(1'b0, tb_pkg::UART_STATUS_OFFSET, 32'h0, rd, err);
        if (!rd[5]) break;
        polls++;
        repeat (16) @(posedge vif.clk_i);
      end
      if (rd[5]) begin
        ok = 1'b0;
        reason = "rx_fifo_still_empty";
      end else begin
        tl_xfer(1'b0, tb_pkg::UART_RDATA_OFFSET, 32'h0, rd, err);
        if (rd[7:0] !== vals[k]) begin
          ok = 1'b0;
          reason = "rdata_mismatch";
        end
        if (rd[31:8] !== 24'h0) begin
          ok = 1'b0;
          reason = "rdata_reserved_nonzero";
        end
        if (err) begin
          ok = 1'b0;
          reason = "rdata_read_error";
        end
      end
    end

    if (vif.intr_rx_frame_err_o || vif.intr_rx_break_err_o ||
        vif.intr_rx_overflow_o || vif.intr_rx_parity_err_o) begin
      ok = 1'b0;
      reason = "unexpected_error_intr";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_011_intent_ai_register_rdata_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_011_intent_ai_register_rdata_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_011_intent_ai_register_rdata_basic(pass_count, fail_count);
  endtask

endmodule

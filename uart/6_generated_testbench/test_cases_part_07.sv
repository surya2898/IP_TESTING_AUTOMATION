module test_cases_part_07 (
  tb_if vif
);

  task automatic do_reset();
    vif.rst_ni   = 1'b0;
    vif.cio_rx_i = 1'b1;
    vif.tl_i     = tlul_pkg::TL_H2D_DEFAULT;
    repeat (5) @(posedge vif.clk_i);
    vif.rst_ni = 1'b1;
    repeat (3) @(posedge vif.clk_i);
  endtask

  task automatic tl_access(input logic write, input logic [31:0] addr,
                           input logic [31:0] wdata, output logic [31:0] rdata);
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
    @(posedge vif.clk_i);
    vif.tl_i = tlul_pkg::TL_H2D_DEFAULT;
  endtask

  task automatic rx_frame(input logic [7:0] data, input int unsigned cpb);
    vif.cio_rx_i = 1'b0;
    repeat (cpb) @(posedge vif.clk_i);
    for (int i = 0; i < 8; i++) begin
      vif.cio_rx_i = data[i];
      repeat (cpb) @(posedge vif.clk_i);
    end
    vif.cio_rx_i = 1'b1;
    repeat (2 * cpb) @(posedge vif.clk_i);
  endtask

  task automatic test_007_intent_ai_register_fifo_status_basic(
    inout int unsigned pass_count, inout int unsigned fail_count);
    logic [31:0] rd;
    logic [31:0] st;
    string       reason;
    bit          ok;
    ok     = 1'b1;
    reason = "";
    do_reset();

    // Initial status must be empty
    tl_access(1'b0, tb_pkg::UART_FIFO_STATUS_OFFSET, 32'h0, st);
    if ((st & tb_pkg::UART_FIFO_STATUS_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "fifo_status_not_empty_after_reset";
    end

    // Clear FIFOs, TX disabled so TX level stays observable
    tl_access(1'b1, tb_pkg::UART_FIFO_CTRL_OFFSET, 32'h3, rd);
    tl_access(1'b1, tb_pkg::UART_CTRL_OFFSET, 32'h0, rd);
    for (int i = 0; i < 3; i++)
      tl_access(1'b1, tb_pkg::UART_WDATA_OFFSET, 32'h30 + i, rd);
    repeat (4) @(posedge vif.clk_i);
    tl_access(1'b0, tb_pkg::UART_FIFO_STATUS_OFFSET, 32'h0, st);
    if (st[7:0] !== 8'd3) begin
      ok = 1'b0;
      reason = "txlvl_mismatch";
    end
    if ((st & ~tb_pkg::UART_FIFO_STATUS_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "reserved_bits_nonzero_tx";
    end

    // Receive two frames with fast baud (NCO max, ~16 clks/bit)
    tl_access(1'b1, tb_pkg::UART_CTRL_OFFSET, 32'hFFFF0000 | tb_pkg::CTRL_RX_EN, rd);
    repeat (20) @(posedge vif.clk_i);
    rx_frame(8'hA5, 18);
    rx_frame(8'h3C, 18);
    repeat (40) @(posedge vif.clk_i);
    tl_access(1'b0, tb_pkg::UART_FIFO_STATUS_OFFSET, 32'h0, st);
    if (st[23:16] !== 8'd2) begin
      ok = 1'b0;
      reason = "rxlvl_mismatch";
    end
    if (st[7:0] !== 8'd3) begin
      ok = 1'b0;
      reason = "txlvl_changed";
    end
    if ((st & ~tb_pkg::UART_FIFO_STATUS_RESET_MASK) !== 32'h0) begin
      ok = 1'b0;
      reason = "reserved_bits_nonzero_rx";
    end

    // Read one RX byte, level must drop to 1
    tl_access(1'b0, tb_pkg::UART_RDATA_OFFSET, 32'h0, rd);
    if (rd[7:0] !== 8'hA5) begin
      ok = 1'b0;
      reason = "rdata_mismatch";
    end
    repeat (4) @(posedge vif.clk_i);
    tl_access(1'b0, tb_pkg::UART_FIFO_STATUS_OFFSET, 32'h0, st);
    if (st[23:16] !== 8'd1) begin
      ok = 1'b0;
      reason = "rxlvl_after_read_mismatch";
    end
    if (vif.tl_o.d_error !== 1'b0) begin
      ok = 1'b0;
      reason = "bus_error";
    end

    if (ok) begin
      pass_count++;
      $display("TEST_RESULT: test_007_intent_ai_register_fifo_status_basic PASS");
    end else begin
      fail_count++;
      $display("TEST_RESULT: test_007_intent_ai_register_fifo_status_basic FAIL reason=%s", reason);
    end
  endtask

  task automatic run_all(inout int unsigned pass_count, inout int unsigned fail_count);
    test_007_intent_ai_register_fifo_status_basic(pass_count, fail_count);
  endtask

endmodule

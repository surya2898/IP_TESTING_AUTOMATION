module monitor (
  tb_if vif
);

  // Event counters
  int unsigned cnt_tx_watermark;
  int unsigned cnt_tx_empty;
  int unsigned cnt_rx_watermark;
  int unsigned cnt_tx_done;
  int unsigned cnt_rx_overflow;
  int unsigned cnt_rx_frame_err;
  int unsigned cnt_rx_break_err;
  int unsigned cnt_rx_timeout;
  int unsigned cnt_rx_parity_err;
  int unsigned cnt_tx_bits;
  int unsigned cnt_rsp;
  int unsigned cnt_alert;
  int unsigned cnt_lsio;
  int unsigned cnt_x_errors;

  // Sticky seen flags
  logic seen_rx_break_err;
  logic seen_rx_timeout;
  logic seen_rx_frame_err;

  // Last observed response
  logic [31:0] last_rdata;
  logic        last_rsp_error;

  logic prev_tx_watermark, prev_tx_empty, prev_rx_watermark, prev_tx_done;
  logic prev_rx_overflow, prev_rx_frame_err, prev_rx_break_err;
  logic prev_rx_timeout, prev_rx_parity_err, prev_tx, prev_lsio;

  initial begin
    cnt_tx_watermark  = 0;
    cnt_tx_empty      = 0;
    cnt_rx_watermark  = 0;
    cnt_tx_done       = 0;
    cnt_rx_overflow   = 0;
    cnt_rx_frame_err  = 0;
    cnt_rx_break_err  = 0;
    cnt_rx_timeout    = 0;
    cnt_rx_parity_err = 0;
    cnt_tx_bits       = 0;
    cnt_rsp           = 0;
    cnt_alert         = 0;
    cnt_lsio          = 0;
    cnt_x_errors      = 0;
    seen_rx_break_err = 1'b0;
    seen_rx_timeout   = 1'b0;
    seen_rx_frame_err = 1'b0;
    last_rdata        = 32'h0;
    last_rsp_error    = 1'b0;
    prev_tx_watermark = 1'b0;
    prev_tx_empty     = 1'b0;
    prev_rx_watermark = 1'b0;
    prev_tx_done      = 1'b0;
    prev_rx_overflow  = 1'b0;
    prev_rx_frame_err = 1'b0;
    prev_rx_break_err = 1'b0;
    prev_rx_timeout   = 1'b0;
    prev_rx_parity_err = 1'b0;
    prev_tx           = 1'b1;
    prev_lsio         = 1'b0;
  end

  // Interrupt rising edge tracking and response capture
  always @(posedge vif.clk_i) begin
    if (vif.rst_ni) begin
      if (vif.intr_tx_watermark_o && !prev_tx_watermark) cnt_tx_watermark++;
      if (vif.intr_tx_empty_o && !prev_tx_empty) cnt_tx_empty++;
      if (vif.intr_rx_watermark_o && !prev_rx_watermark) cnt_rx_watermark++;
      if (vif.intr_tx_done_o && !prev_tx_done) cnt_tx_done++;
      if (vif.intr_rx_overflow_o && !prev_rx_overflow) cnt_rx_overflow++;
      if (vif.intr_rx_frame_err_o && !prev_rx_frame_err) begin
        cnt_rx_frame_err++;
        seen_rx_frame_err = 1'b1;
      end
      if (vif.intr_rx_break_err_o && !prev_rx_break_err) begin
        cnt_rx_break_err++;
        seen_rx_break_err = 1'b1;
      end
      if (vif.intr_rx_timeout_o && !prev_rx_timeout) begin
        cnt_rx_timeout++;
        seen_rx_timeout = 1'b1;
      end
      if (vif.intr_rx_parity_err_o && !prev_rx_parity_err) cnt_rx_parity_err++;
      if (vif.cio_tx_o != prev_tx) cnt_tx_bits++;
      if (vif.lsio_trigger_o && !prev_lsio) cnt_lsio++;
      if (vif.tl_o.d_valid && vif.tl_i.d_ready) begin
        cnt_rsp++;
        last_rdata     = vif.tl_o.d_data;
        last_rsp_error = vif.tl_o.d_error;
      end
      if (vif.alert_tx_o[0].alert_p != vif.alert_tx_o[0].alert_n) cnt_alert++;
      if ($isunknown({vif.intr_tx_watermark_o, vif.intr_tx_empty_o,
                      vif.intr_rx_watermark_o, vif.intr_tx_done_o,
                      vif.intr_rx_overflow_o, vif.intr_rx_frame_err_o,
                      vif.intr_rx_break_err_o, vif.intr_rx_timeout_o,
                      vif.intr_rx_parity_err_o, vif.cio_tx_o,
                      vif.cio_tx_en_o, vif.tl_o.d_valid, vif.tl_o.a_ready}))
        cnt_x_errors++;
    end
    prev_tx_watermark  = vif.intr_tx_watermark_o;
    prev_tx_empty      = vif.intr_tx_empty_o;
    prev_rx_watermark  = vif.intr_rx_watermark_o;
    prev_tx_done       = vif.intr_tx_done_o;
    prev_rx_overflow   = vif.intr_rx_overflow_o;
    prev_rx_frame_err  = vif.intr_rx_frame_err_o;
    prev_rx_break_err  = vif.intr_rx_break_err_o;
    prev_rx_timeout    = vif.intr_rx_timeout_o;
    prev_rx_parity_err = vif.intr_rx_parity_err_o;
    prev_tx            = vif.cio_tx_o;
    prev_lsio          = vif.lsio_trigger_o;
  end

  // Clear sticky flags
  task automatic clear_seen();
    seen_rx_break_err = 1'b0;
    seen_rx_timeout   = 1'b0;
    seen_rx_frame_err = 1'b0;
  endtask

  // Wait for break interrupt with timeout; ok=1 if seen
  task automatic wait_rx_break_err(input int unsigned max_clks, output logic ok);
    int unsigned n;
    n = 0;
    while (!vif.intr_rx_break_err_o && n < max_clks) begin
      @(posedge vif.clk_i);
      n++;
    end
    ok = vif.intr_rx_break_err_o;
  endtask

  task automatic wait_rx_timeout(input int unsigned max_clks, output logic ok);
    int unsigned n;
    n = 0;
    while (!vif.intr_rx_timeout_o && n < max_clks) begin
      @(posedge vif.clk_i);
      n++;
    end
    ok = vif.intr_rx_timeout_o;
  endtask

  task automatic wait_rx_frame_err(input int unsigned max_clks, output logic ok);
    int unsigned n;
    n = 0;
    while (!vif.intr_rx_frame_err_o && n < max_clks) begin
      @(posedge vif.clk_i);
      n++;
    end
    ok = vif.intr_rx_frame_err_o;
  endtask

  // Returns 1 if any unexpected error interrupt (other than the excepted mask) is high.
  // mask bits follow tb_pkg interrupt positions.
  function automatic logic unexpected_intr(input logic [8:0] allowed);
    logic [8:0] cur;
    cur = {vif.intr_tx_empty_o, vif.intr_rx_parity_err_o, vif.intr_rx_timeout_o,
           vif.intr_rx_break_err_o, vif.intr_rx_frame_err_o, vif.intr_rx_overflow_o,
           vif.intr_tx_done_o, vif.intr_rx_watermark_o, vif.intr_tx_watermark_o};
    return |(cur & ~allowed);
  endfunction

endmodule

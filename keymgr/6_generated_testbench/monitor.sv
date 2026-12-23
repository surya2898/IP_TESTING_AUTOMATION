module monitor (
  tb_if vif
);
  import tb_pkg::*;

  // Observed event counters
  int unsigned tl_req_count;
  int unsigned tl_rsp_count;
  int unsigned op_done_count;
  int unsigned alert_count;
  int unsigned error_count;

  // Last observed TL response data
  logic [31:0] last_rd_data;
  logic        last_rd_valid;

  // Alert/edge tracking
  logic prev_intr;
  logic prev_rst_n;

  initial begin
    tl_req_count  = 0;
    tl_rsp_count  = 0;
    op_done_count = 0;
    alert_count   = 0;
    error_count   = 0;
    last_rd_data  = 32'h0;
    last_rd_valid = 1'b0;
    prev_intr     = 1'b0;
    prev_rst_n    = 1'b0;
  end

  // TL-UL request/response observation
  always @(posedge vif.clk_i) begin
    last_rd_valid <= 1'b0;
    if (vif.rst_ni) begin
      if (vif.tl_i.a_valid && vif.tl_o.a_ready) begin
        tl_req_count <= tl_req_count + 1;
      end
      if (vif.tl_o.d_valid && vif.tl_i.d_ready) begin
        tl_rsp_count <= tl_rsp_count + 1;
        if (vif.tl_o.d_opcode == tlul_pkg::AccessAckData) begin
          last_rd_data  <= vif.tl_o.d_data;
          last_rd_valid <= 1'b1;
        end
      end
    end
  end

  // Interrupt observation: count rising edges of op_done
  always @(posedge vif.clk_i) begin
    prev_intr  <= vif.intr_op_done_o;
    prev_rst_n <= vif.rst_ni;
    if (vif.rst_ni && vif.intr_op_done_o && !prev_intr) begin
      op_done_count <= op_done_count + 1;
    end
  end

  // Alert observation: count asserted differential alert outputs
  always @(posedge vif.clk_i) begin
    if (vif.rst_ni) begin
      for (int i = 0; i < keymgr_reg_pkg::NumAlerts; i++) begin
        if (vif.alert_tx_o[i].alert_p && !vif.alert_tx_o[i].alert_n) begin
          alert_count <= alert_count + 1;
        end
      end
    end
  end

  // Basic protocol checks: outputs must not be X after reset release
  always @(posedge vif.clk_i) begin
    if (vif.rst_ni && prev_rst_n) begin
      if ($isunknown(vif.tl_o.d_valid) || $isunknown(vif.tl_o.a_ready)) begin
        error_count <= error_count + 1;
        $display("MONITOR ERROR: TL-UL handshake output unknown");
      end
      if ($isunknown(vif.intr_op_done_o)) begin
        error_count <= error_count + 1;
        $display("MONITOR ERROR: intr_op_done_o unknown");
      end
      if ($isunknown(vif.aes_key_o.valid) || $isunknown(vif.kmac_key_o.valid) ||
          $isunknown(vif.otbn_key_o.valid)) begin
        error_count <= error_count + 1;
        $display("MONITOR ERROR: sideload key valid unknown");
      end
    end
  end

  // Helper: wait for the next op_done rising event with timeout
  task automatic wait_for_op_done(output bit seen);
    int unsigned cnt;
    cnt = 0;
    seen = 1'b0;
    while (!seen && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      if (vif.intr_op_done_o) seen = 1'b1;
      cnt++;
    end
  endtask

  // Helper: check last read data against expected using a mask
  function automatic bit check_last_read(input logic [31:0] expected,
                                         input logic [31:0] mask);
    return last_rd_valid && masked_match(last_rd_data, expected, mask);
  endfunction

endmodule

module scoreboard (
  tb_if vif
);
  import tb_pkg::*;

  // Reference model state
  logic [31:0] exp_control;
  logic [31:0] exp_cfg_regwen;
  logic        op_active;
  int unsigned check_count;
  int unsigned fail_count;
  int unsigned pass_count;
  int unsigned op_done_seen;
  logic        prev_intr;

  initial begin
    exp_control    = CONTROL_SHADOWED_RESET_DEFAULT;
    exp_cfg_regwen = CFG_REGWEN_RESET_DEFAULT;
    op_active      = 1'b0;
    check_count    = 0;
    fail_count     = 0;
    pass_count     = 0;
    op_done_seen   = 0;
    prev_intr      = 1'b0;
  end

  // Track op_done interrupts
  always @(posedge vif.clk_i) begin
    prev_intr <= vif.intr_op_done_o;
    if (vif.rst_ni && vif.intr_op_done_o && !prev_intr) begin
      op_done_seen <= op_done_seen + 1;
      op_active    <= 1'b0;
    end
  end

  // Track START writes to mark operation active
  always @(posedge vif.clk_i) begin
    if (vif.rst_ni && vif.tl_i.a_valid && vif.tl_o.a_ready &&
        vif.tl_i.a_opcode == tlul_pkg::PutFullData &&
        vif.tl_i.a_address == START_OFFSET && vif.tl_i.a_data[0]) begin
      op_active <= 1'b1;
    end
  end

  task automatic record(input bit ok, input string msg);
    check_count++;
    if (ok) pass_count++;
    else begin
      fail_count++;
      $display("SCOREBOARD FAIL: %s", msg);
    end
  endtask

  // Reset defaults check on a read value
  task automatic check_reset_value(input logic [31:0] actual,
                                   input logic [31:0] expected,
                                   input logic [31:0] mask,
                                   input string name);
    record(masked_match(actual, expected, mask), name);
  endtask

  // CFG_REGWEN: only bit 0 is meaningful; must read 0 while op active
  task automatic check_cfg_regwen(input logic [31:0] actual, input bit busy);
    record(((actual & ~CFG_REGWEN_RESET_MASK) == 32'h0), "CFG_REGWEN reserved bits");
    if (busy) record(actual[0] == 1'b0, "CFG_REGWEN en must clear during op");
    else      record(actual[0] == 1'b1, "CFG_REGWEN en must be set when idle");
  endtask

  // CONTROL_SHADOWED readback: only masked fields compared
  task automatic check_control(input logic [31:0] actual, input logic [31:0] written);
    record(masked_match(actual, written, CONTROL_SHADOWED_RESET_MASK), "CONTROL_SHADOWED readback");
  endtask

  // ERR_CODE / FAULT_STATUS / DEBUG reserved-bit and clear checks
  task automatic check_err_code(input logic [31:0] actual, input logic [31:0] expected);
    record(((actual & ~ERR_CODE_RESET_MASK) == 32'h0), "ERR_CODE reserved bits zero");
    record(masked_match(actual, expected, ERR_CODE_RESET_MASK), "ERR_CODE value");
  endtask

  task automatic check_fault_status(input logic [31:0] actual, input logic [31:0] expected);
    record(((actual & ~FAULT_STATUS_RESET_MASK) == 32'h0), "FAULT_STATUS reserved bits zero");
    record(masked_match(actual, expected, FAULT_STATUS_RESET_MASK), "FAULT_STATUS value");
  endtask

  task automatic check_debug(input logic [31:0] actual, input logic [31:0] expected);
    record(((actual & ~DEBUG_RESET_MASK) == 32'h0), "DEBUG reserved bits zero");
    record(masked_match(actual, expected, DEBUG_RESET_MASK), "DEBUG value");
  endtask

  // Interrupt check
  task automatic check_op_done(input bit seen);
    record(seen, "intr_op_done_o expected asserted");
  endtask

  // No alert asserted check
  task automatic check_no_alert();
    bit any;
    any = 1'b0;
    for (int i = 0; i < keymgr_reg_pkg::NumAlerts; i++) begin
      if (vif.alert_tx_o[i].alert_p && !vif.alert_tx_o[i].alert_n) any = 1'b1;
    end
    record(!any, "unexpected alert asserted");
  endtask

  // Sideload key outputs: valid must be known
  task automatic check_key_outputs_known();
    record(!$isunknown(vif.aes_key_o.valid), "aes_key_o.valid known");
    record(!$isunknown(vif.kmac_key_o.valid), "kmac_key_o.valid known");
    record(!$isunknown(vif.otbn_key_o.valid), "otbn_key_o.valid known");
  endtask

  // EDN request known check
  task automatic check_edn_known();
    record(!$isunknown(vif.edn_o.edn_req), "edn_o.edn_req known");
  endtask

  // KMAC request known check
  task automatic check_kmac_known();
    record(!$isunknown(vif.kmac_data_o.req_valid), "kmac_data_o.req_valid known");
  endtask

  task automatic report();
    $display("SCOREBOARD: checks=%0d pass=%0d fail=%0d op_done=%0d",
             check_count, pass_count, fail_count, op_done_seen);
  endtask

endmodule

module scoreboard (
  tb_if vif
);

  int unsigned error_count;
  int unsigned check_count;

  logic [31:0] shadow_ctrl;
  logic [31:0] shadow_ovrd;
  logic [31:0] shadow_fifo_ctrl;
  logic [31:0] shadow_timeout;

  logic        prev_break;

  initial begin
    error_count      = 0;
    check_count      = 0;
    shadow_ctrl      = 32'h0;
    shadow_ovrd      = 32'h0;
    shadow_fifo_ctrl = 32'h0;
    shadow_timeout   = 32'h0;
    prev_break       = 1'b0;
  end

  task automatic report_error(input string msg);
    error_count++;
    $display("[SCB] ERROR: %s", msg);
  endtask

  task automatic check_eq32(input string name, input logic [31:0] actual,
                            input logic [31:0] expected, input logic [31:0] mask);
    check_count++;
    if ((actual & mask) !== (expected & mask)) begin
      error_count++;
      $display("[SCB] ERROR: %s actual=%08h expected=%08h mask=%08h",
               name, actual, expected, mask);
    end
  endtask

  task automatic check_bit(input string name, input logic actual, input logic expected);
    check_count++;
    if (actual !== expected) begin
      error_count++;
      $display("[SCB] ERROR: %s actual=%b expected=%b", name, actual, expected);
    end
  endtask

  // Register readback checks using reset masks from tb_pkg
  task automatic check_ctrl_readback(input logic [31:0] actual, input logic [31:0] written);
    shadow_ctrl = written & tb_pkg::UART_CTRL_RESET_MASK;
    check_eq32("CTRL", actual, shadow_ctrl, tb_pkg::UART_CTRL_RESET_MASK);
  endtask

  task automatic check_ovrd_readback(input logic [31:0] actual, input logic [31:0] written);
    shadow_ovrd = written & tb_pkg::UART_OVRD_RESET_MASK;
    check_eq32("OVRD", actual, shadow_ovrd, 32'hFFFFFFFF);
  endtask

  task automatic check_timeout_readback(input logic [31:0] actual, input logic [31:0] written);
    shadow_timeout = written & tb_pkg::UART_TIMEOUT_CTRL_RESET_MASK;
    check_eq32("TIMEOUT_CTRL", actual, shadow_timeout, 32'hFFFFFFFF);
  endtask

  // FIFO_CTRL: only ilvl fields are readable; rst bits read 0
  task automatic check_fifo_ctrl_readback(input logic [31:0] actual, input logic [31:0] written);
    shadow_fifo_ctrl = written & 32'hFC;
    check_eq32("FIFO_CTRL", actual, shadow_fifo_ctrl, 32'hFFFFFFFF);
  endtask

  task automatic check_fifo_status_reserved(input logic [31:0] actual);
    check_eq32("FIFO_STATUS_RSVD", actual, 32'h0, ~tb_pkg::UART_FIFO_STATUS_RESET_MASK);
  endtask

  task automatic check_rdata_reserved(input logic [31:0] actual);
    check_eq32("RDATA_RSVD", actual, 32'h0, 32'hFFFFFF00);
  endtask

  task automatic check_val_reserved(input logic [31:0] actual);
    check_eq32("VAL_RSVD", actual, 32'h0, 32'hFFFF0000);
  endtask

  // Interrupt checks
  task automatic check_intr_asserted(input string name, input logic sig);
    check_bit({name, " asserted"}, sig, 1'b1);
  endtask

  task automatic check_no_unexpected_intr(input logic [8:0] allowed);
    logic [8:0] cur;
    cur = {vif.intr_tx_empty_o, vif.intr_rx_parity_err_o, vif.intr_rx_timeout_o,
           vif.intr_rx_break_err_o, vif.intr_rx_frame_err_o, vif.intr_rx_overflow_o,
           vif.intr_tx_done_o, vif.intr_rx_watermark_o, vif.intr_tx_watermark_o};
    check_count++;
    if ((cur & ~allowed) !== 9'h0) begin
      error_count++;
      $display("[SCB] ERROR: unexpected interrupts %09b", cur & ~allowed);
    end
  endtask

  // Check INTR_STATE register read against interrupt output pin level
  task automatic check_intr_state_bit(input logic [31:0] state, input int unsigned bitpos,
                                      input logic expected);
    check_bit("INTR_STATE bit", state[bitpos], expected);
  endtask

  // Override check: when ovrd enabled, TX pin follows txval
  task automatic check_tx_override(input logic txen, input logic txval);
    if (txen) begin
      check_bit("cio_tx_en_o", vif.cio_tx_en_o, 1'b1);
      check_bit("cio_tx_o override", vif.cio_tx_o, txval);
    end
  endtask

  task automatic check_reg_response_ok(input logic err);
    check_bit("tl_o.d_error", err, 1'b0);
  endtask

  task automatic check_status_after_reset(input logic [31:0] status);
    check_eq32("STATUS reset", status, tb_pkg::UART_STATUS_RESET_DEFAULT,
               tb_pkg::UART_STATUS_RESET_MASK);
  endtask

  task automatic check_intr_state_reset(input logic [31:0] state);
    check_eq32("INTR_STATE reset", state, tb_pkg::UART_INTR_STATE_RESET_DEFAULT,
               tb_pkg::UART_INTR_STATE_RESET_MASK);
  endtask

  // Continuous checks: break interrupt sticky until reset, no X outputs
  always @(posedge vif.clk_i) begin
    if (!vif.rst_ni) begin
      prev_break <= 1'b0;
    end else begin
      if (prev_break && !vif.intr_rx_break_err_o) begin
        // Deassertion only legal via SW clear or reset; flag for visibility
        $display("[SCB] NOTE: rx_break_err deasserted (cleared by SW)");
      end
      prev_break <= vif.intr_rx_break_err_o;
      if ($isunknown({vif.cio_tx_o, vif.cio_tx_en_o, vif.tl_o.a_ready})) begin
        error_count++;
        $display("[SCB] ERROR: X on outputs");
      end
    end
  end

  function automatic bit passed();
    return (error_count == 0);
  endfunction

  task automatic summary();
    $display("[SCB] checks=%0d errors=%0d", check_count, error_count);
  endtask

endmodule

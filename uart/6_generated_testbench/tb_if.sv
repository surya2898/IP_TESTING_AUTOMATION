interface tb_if (
  input logic clk_i
);
  import uart_reg_pkg::*;

  logic                                   rst_ni;
  tlul_pkg::tl_h2d_t                      tl_i;
  tlul_pkg::tl_d2h_t                      tl_o;
  prim_alert_pkg::alert_rx_t [NumAlerts-1:0] alert_rx_i;
  prim_alert_pkg::alert_tx_t [NumAlerts-1:0] alert_tx_o;
  top_racl_pkg::racl_policy_vec_t         racl_policies_i;
  top_racl_pkg::racl_error_log_t          racl_error_o;
  logic                                   lsio_trigger_o;
  logic                                   cio_rx_i;
  logic                                   cio_tx_o;
  logic                                   cio_tx_en_o;
  logic                                   intr_tx_watermark_o;
  logic                                   intr_tx_empty_o;
  logic                                   intr_rx_watermark_o;
  logic                                   intr_tx_done_o;
  logic                                   intr_rx_overflow_o;
  logic                                   intr_rx_frame_err_o;
  logic                                   intr_rx_break_err_o;
  logic                                   intr_rx_timeout_o;
  logic                                   intr_rx_parity_err_o;

  initial begin
    rst_ni          = 1'b0;
    tl_i            = '0;
    tl_i.d_ready    = 1'b1;
    alert_rx_i      = '0;
    racl_policies_i = '0;
    cio_rx_i        = 1'b1;
  end

endinterface

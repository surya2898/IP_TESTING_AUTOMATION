interface tb_if (
  input logic clk_i,
  input logic clk_edn_i
);

  // Reset signals (active low)
  logic rst_ni;
  logic rst_shadowed_ni;
  logic rst_edn_ni;

  // TL-UL register bus
  tlul_pkg::tl_h2d_t tl_i;
  tlul_pkg::tl_d2h_t tl_o;

  // Key outputs
  keymgr_pkg::hw_key_req_t   aes_key_o;
  keymgr_pkg::hw_key_req_t   kmac_key_o;
  keymgr_pkg::otbn_key_req_t otbn_key_o;

  // KMAC app interface
  kmac_pkg::app_req_t kmac_data_o;
  kmac_pkg::app_rsp_t kmac_data_i;
  logic               kmac_en_masking_i;

  // Life cycle / OTP / flash / ROM inputs
  lc_ctrl_pkg::lc_tx_t           lc_keymgr_en_i;
  lc_ctrl_pkg::lc_keymgr_div_t   lc_keymgr_div_i;
  otp_ctrl_pkg::otp_keymgr_key_t otp_key_i;
  otp_ctrl_pkg::otp_device_id_t  otp_device_id_i;
  flash_ctrl_pkg::keymgr_flash_t flash_i;
  rom_ctrl_pkg::keymgr_data_t    rom_digest_i;

  // EDN
  edn_pkg::edn_req_t edn_o;
  edn_pkg::edn_rsp_t edn_i;

  // Interrupt
  logic intr_op_done_o;

  // Alerts
  prim_alert_pkg::alert_rx_t [keymgr_reg_pkg::NumAlerts-1:0] alert_rx_i;
  prim_alert_pkg::alert_tx_t [keymgr_reg_pkg::NumAlerts-1:0] alert_tx_o;

  // Drive all inputs to safe idle values
  task automatic init_inputs();
    tl_i              = '0;
    tl_i.d_ready      = 1'b1;
    kmac_data_i       = '0;
    kmac_en_masking_i = 1'b1;
    lc_keymgr_en_i    = lc_ctrl_pkg::On;
    lc_keymgr_div_i   = '0;
    otp_key_i         = '0;
    otp_device_id_i   = '0;
    flash_i           = '0;
    rom_digest_i      = '0;
    edn_i             = '0;
    alert_rx_i        = '0;
  endtask

endinterface

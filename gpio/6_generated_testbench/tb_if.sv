interface tb_if (
  input logic clk_i
);
  import gpio_pkg::*;
  import gpio_reg_pkg::*;

  logic                                          rst_ni;
  logic                                          strap_en_i;
  gpio_straps_t                                  sampled_straps_o;
  tlul_pkg::tl_h2d_t                             tl_i;
  tlul_pkg::tl_d2h_t                             tl_o;
  logic [NumIOs-1:0]                             intr_gpio_o;
  prim_alert_pkg::alert_rx_t [NumAlerts-1:0]     alert_rx_i;
  prim_alert_pkg::alert_tx_t [NumAlerts-1:0]     alert_tx_o;
  top_racl_pkg::racl_policy_vec_t                racl_policies_i;
  top_racl_pkg::racl_error_log_t                 racl_error_o;
  logic [NumIOs-1:0]                             cio_gpio_i;
  logic [NumIOs-1:0]                             cio_gpio_o;
  logic [NumIOs-1:0]                             cio_gpio_en_o;

  clocking cb @(posedge clk_i);
    default input #1step output #1;
    output rst_ni;
    output strap_en_i;
    output tl_i;
    output alert_rx_i;
    output racl_policies_i;
    output cio_gpio_i;
    input  sampled_straps_o;
    input  tl_o;
    input  intr_gpio_o;
    input  alert_tx_o;
    input  racl_error_o;
    input  cio_gpio_o;
    input  cio_gpio_en_o;
  endclocking

  task automatic init_inputs();
    rst_ni          = 1'b0;
    strap_en_i      = 1'b0;
    tl_i            = '0;
    tl_i.a_opcode   = tlul_pkg::Get;
    tl_i.d_ready    = 1'b1;
    alert_rx_i      = '0;
    racl_policies_i = '1;
    cio_gpio_i      = '0;
  endtask

endinterface

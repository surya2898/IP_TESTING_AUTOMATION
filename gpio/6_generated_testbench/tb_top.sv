module tb_top;
  import gpio_pkg::*;
  import gpio_reg_pkg::*;

  logic clk;

  initial clk = 1'b0;
  always #5 clk = ~clk;

  tb_if vif (.clk_i(clk));

  gpio dut (
    .clk_i            (clk),
    .rst_ni           (vif.rst_ni),
    .strap_en_i       (vif.strap_en_i),
    .sampled_straps_o (vif.sampled_straps_o),
    .tl_i             (vif.tl_i),
    .tl_o             (vif.tl_o),
    .intr_gpio_o      (vif.intr_gpio_o),
    .alert_rx_i       (vif.alert_rx_i),
    .alert_tx_o       (vif.alert_tx_o),
    .racl_policies_i  (vif.racl_policies_i),
    .racl_error_o     (vif.racl_error_o),
    .cio_gpio_i       (vif.cio_gpio_i),
    .cio_gpio_o       (vif.cio_gpio_o),
    .cio_gpio_en_o    (vif.cio_gpio_en_o)
  );

  tb_driver u_driver (
    .clk_i  (clk),
    .rst_ni (vif.rst_ni)
  );

  tb_monitor u_monitor (
    .clk_i          (clk),
    .rst_ni         (vif.rst_ni),
    .strap_en_i     (vif.strap_en_i),
    .intr_gpio_o    (vif.intr_gpio_o),
    .cio_gpio_i     (vif.cio_gpio_i),
    .cio_gpio_o     (vif.cio_gpio_o),
    .cio_gpio_en_o  (vif.cio_gpio_en_o),
    .tl_d_valid     (vif.tl_o.d_valid),
    .tl_d_data      (vif.tl_o.d_data),
    .tl_d_error     (vif.tl_o.d_error),
    .racl_err_valid (vif.racl_error_o.valid)
  );

  tb_scoreboard u_scoreboard (
    .clk_i          (clk),
    .rst_ni         (vif.rst_ni),
    .strap_en_i     (vif.strap_en_i),
    .cio_gpio_i     (vif.cio_gpio_i),
    .cio_gpio_o     (vif.cio_gpio_o),
    .cio_gpio_en_o  (vif.cio_gpio_en_o),
    .intr_gpio_o    (vif.intr_gpio_o),
    .racl_err_valid (vif.racl_error_o.valid),
    .alert_p        (vif.alert_tx_o[0].alert_p)
  );

  test_cases u_tests (.vif(vif));

  initial begin
    vif.init_inputs();
    repeat (4) @(posedge clk);
    vif.rst_ni = 1'b1;
  end

  initial begin
    #2000000;
    $display("TB_TIMEOUT");
    $finish;
  end

endmodule

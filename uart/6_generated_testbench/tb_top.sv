`timescale 1ns/1ps

module tb_top;

  logic clk_i;

  tb_if vif (.clk_i(clk_i));

  uart #(
    .EnableRacl(1'b0),
    .RaclErrorRsp(1'b0)
  ) dut (
    .clk_i                (clk_i),
    .rst_ni               (vif.rst_ni),
    .tl_i                 (vif.tl_i),
    .tl_o                 (vif.tl_o),
    .alert_rx_i           (vif.alert_rx_i),
    .alert_tx_o           (vif.alert_tx_o),
    .racl_policies_i      (vif.racl_policies_i),
    .racl_error_o         (vif.racl_error_o),
    .lsio_trigger_o       (vif.lsio_trigger_o),
    .cio_rx_i             (vif.cio_rx_i),
    .cio_tx_o             (vif.cio_tx_o),
    .cio_tx_en_o          (vif.cio_tx_en_o),
    .intr_tx_watermark_o  (vif.intr_tx_watermark_o),
    .intr_tx_empty_o      (vif.intr_tx_empty_o),
    .intr_rx_watermark_o  (vif.intr_rx_watermark_o),
    .intr_tx_done_o       (vif.intr_tx_done_o),
    .intr_rx_overflow_o   (vif.intr_rx_overflow_o),
    .intr_rx_frame_err_o  (vif.intr_rx_frame_err_o),
    .intr_rx_break_err_o  (vif.intr_rx_break_err_o),
    .intr_rx_timeout_o    (vif.intr_rx_timeout_o),
    .intr_rx_parity_err_o (vif.intr_rx_parity_err_o)
  );

  monitor    u_monitor    (.vif(vif));
  scoreboard u_scoreboard (.vif(vif));
  driver     u_driver     (.vif(vif));
  test_cases u_tests      (.vif(vif));

  initial clk_i = 1'b0;
  always #5 clk_i = ~clk_i;

  int pass_count;
  int fail_count;

  initial begin
    pass_count = 0;
    fail_count = 0;
    u_driver.apply_reset(10);
    u_tests.run_all(pass_count, fail_count);
    u_scoreboard.summary();
    if (fail_count == 0 && u_scoreboard.passed()) $display("TB_RESULT PASS");
    else $display("TB_RESULT FAIL");
    $finish;
  end

  initial begin
    #200000000;
    $display("TB_RESULT TIMEOUT");
    $finish;
  end

endmodule

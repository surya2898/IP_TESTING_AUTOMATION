module tb_top;

  logic clk;
  logic clk_edn;

  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  initial begin
    clk_edn = 1'b0;
    forever #6 clk_edn = ~clk_edn;
  end

  tb_if u_if (
    .clk_i    (clk),
    .clk_edn_i(clk_edn)
  );

  initial begin
    u_if.rst_ni          = 1'b0;
    u_if.rst_shadowed_ni = 1'b0;
    u_if.rst_edn_ni      = 1'b0;
    u_if.init_inputs();
  end

  keymgr u_dut (
    .clk_i            (clk),
    .rst_ni           (u_if.rst_ni),
    .rst_shadowed_ni  (u_if.rst_shadowed_ni),
    .clk_edn_i        (clk_edn),
    .rst_edn_ni       (u_if.rst_edn_ni),
    .tl_i             (u_if.tl_i),
    .tl_o             (u_if.tl_o),
    .aes_key_o        (u_if.aes_key_o),
    .kmac_key_o       (u_if.kmac_key_o),
    .otbn_key_o       (u_if.otbn_key_o),
    .kmac_data_o      (u_if.kmac_data_o),
    .kmac_data_i      (u_if.kmac_data_i),
    .kmac_en_masking_i(u_if.kmac_en_masking_i),
    .lc_keymgr_en_i   (u_if.lc_keymgr_en_i),
    .lc_keymgr_div_i  (u_if.lc_keymgr_div_i),
    .otp_key_i        (u_if.otp_key_i),
    .otp_device_id_i  (u_if.otp_device_id_i),
    .flash_i          (u_if.flash_i),
    .edn_o            (u_if.edn_o),
    .edn_i            (u_if.edn_i),
    .rom_digest_i     (u_if.rom_digest_i),
    .intr_op_done_o   (u_if.intr_op_done_o),
    .alert_rx_i       (u_if.alert_rx_i),
    .alert_tx_o       (u_if.alert_tx_o)
  );

  driver     u_driver  (.vif(u_if));
  monitor    u_monitor (.vif(u_if));
  scoreboard u_sb      (.vif(u_if));
  test_cases u_tests   (.vif(u_if));

  // Finish once the test suite has reported, or on watchdog timeout.
  initial begin
    wait ((u_tests.pass_count + u_tests.fail_count) != 0);
    repeat (20) @(posedge clk);
    u_sb.report();
    $finish;
  end

  initial begin
    #100000000;
    $display("TB WATCHDOG TIMEOUT");
    $finish;
  end

endmodule

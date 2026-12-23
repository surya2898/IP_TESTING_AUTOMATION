module test_cases (
  tb_if vif
);

  int unsigned pass_count;
  int unsigned fail_count;

  test_cases_part_01 u_part_01 (.vif(vif));
  test_cases_part_02 u_part_02 (.tb(vif));
  test_cases_part_03 u_part_03 (.vif(vif));
  test_cases_part_04 u_part_04 (.tb(vif));
  test_cases_part_05 u_part_05 (.vif(vif));
  test_cases_part_06 u_part_06 (.tb(vif));
  test_cases_part_07 u_part_07 (.vif(vif));
  test_cases_part_08 u_part_08 (.vif(vif));
  test_cases_part_09 u_part_09 (
    .clk_i         (vif.clk_i),
    .rst_ni        (vif.rst_ni),
    .strap_en_i    (vif.strap_en_i),
    .tl_o          (vif.tl_o),
    .intr_gpio_o   (vif.intr_gpio_o),
    .cio_gpio_o    (vif.cio_gpio_o),
    .cio_gpio_en_o (vif.cio_gpio_en_o),
    .racl_error_o  (vif.racl_error_o)
  );

  initial begin
    pass_count = 0;
    fail_count = 0;
    #1;
    u_part_01.run_all(pass_count, fail_count);
    u_part_02.run_all(pass_count, fail_count);
    u_part_03.run_all(pass_count, fail_count);
    u_part_04.run_all(pass_count, fail_count);
    u_part_05.run_all(pass_count, fail_count);
    u_part_06.run_all(pass_count, fail_count);
    u_part_07.run_all(pass_count, fail_count);
    u_part_08.run_all(pass_count, fail_count);
    u_part_09.run_all(pass_count, fail_count);
    $display("TEST_SUITE_RESULT pass_count=%0d fail_count=%0d", pass_count, fail_count);
  end

endmodule

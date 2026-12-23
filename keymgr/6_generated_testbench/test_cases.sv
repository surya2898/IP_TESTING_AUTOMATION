module test_cases (
  tb_if vif
);

  int unsigned pass_count;
  int unsigned fail_count;

  test_cases_part_01 u_part_01 (.vif(vif));
  test_cases_part_02 u_part_02 (.vif(vif));
  test_cases_part_03 u_part_03 (.vif(vif));
  test_cases_part_04 u_part_04 (.vif(vif));
  test_cases_part_05 u_part_05 (.vif(vif));
  test_cases_part_06 u_part_06 (.vif(vif));
  test_cases_part_07 u_part_07 (.vif(vif));
  test_cases_part_08 u_part_08 (.vif(vif));
  test_cases_part_09 u_part_09 (.vif(vif));
  test_cases_part_10 u_part_10 (.vif(vif));

  task automatic run_all(inout int unsigned p, inout int unsigned f);
    u_part_01.run_all(p, f);
    u_part_02.run_all(p, f);
    u_part_03.run_all(p, f);
    u_part_04.run_all(p, f);
    u_part_05.run_all(p, f);
    u_part_06.run_all(p, f);
    u_part_07.run_all(p, f);
    u_part_08.run_all(p, f);
    u_part_09.run_all(p, f);
    u_part_10.run_all(p, f);
    $display("TEST_SUITE_RESULT pass_count=%0d fail_count=%0d", p, f);
  endtask

  initial begin
    pass_count = 0;
    fail_count = 0;
    run_all(pass_count, fail_count);
  end

endmodule

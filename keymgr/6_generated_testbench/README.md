# keymgr SystemVerilog Testbench

Top: `tb_top.sv` (instantiates `keymgr` DUT, clocks, and TB modules).

Files:
- `tb_pkg.sv`: constants, register offsets/masks, helper functions.
- `tb_if.sv`: interface bundling all DUT ports using exact package types.
- `driver.sv`: TL-UL read/write tasks, reset, KMAC/EDN response helpers.
- `monitor.sv`: TL-UL, interrupt, alert, and X-check observation.
- `scoreboard.sv`: register and interrupt checks with pass/fail counters.
- `test_cases.sv` and `test_cases_part_01..10.sv`: ten directed tests
  (CFG_REGWEN, CONTROL_SHADOWED, DEBUG, ERR_CODE, FAULT_STATUS, aes_key,
  EDN, flash, kmac_data, kmac_en_masking).

Compile order: `tb_pkg.sv`, `tb_if.sv`, `driver.sv`, `monitor.sv`,
`scoreboard.sv`, test case parts, `test_cases.sv`, `tb_top.sv` (top).

Verilator lint example:
`verilator --lint-only --top-module tb_top -Wno-fatal <rtl files> <tb files>`

Notes: TL-UL integrity fields are left zero (TODO if the DUT enforces them).
The run ends when the suite reports or when the watchdog expires.

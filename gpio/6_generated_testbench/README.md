# GPIO Testbench

Top-level: `tb_top.sv` (instantiates `gpio`, `tb_if`, driver, monitor, scoreboard and `test_cases`).

Files: `tb_pkg.sv`, `tb_if.sv`, `driver.sv`, `monitor.sv`, `scoreboard.sv`, `test_cases.sv` (plus part files).

Lint example (adjust paths to the OpenTitan checkout and prim include dirs):

```
verilator --lint-only --timing -Wno-fatal --top-module tb_top \
  -Idata/opentitan/hw/ip/prim/rtl \
  -Idata/opentitan/hw/top_earlgrey/ip_autogen/gpio/rtl \
  <DUT packages and RTL> tb_pkg.sv tb_if.sv driver.sv monitor.sv \
  scoreboard.sv test_cases_part_*.sv test_cases.sv tb_top.sv
```

The top generates a clock, initializes inputs through `tb_if::init_inputs`, and releases reset after four cycles. Tests may re-apply reset as needed.

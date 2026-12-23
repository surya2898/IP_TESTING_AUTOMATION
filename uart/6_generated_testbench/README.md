# UART Testbench

Compact SystemVerilog testbench for the OpenTitan `uart` IP.

## Files
- `tb_pkg.sv`: register offsets, masks, interrupt bit positions.
- `tb_if.sv`: interface bundling DUT signals.
- `driver.sv`: reset, TL-UL register access, and RX serial stimulus tasks.
- `monitor.sv`: interrupt, TX pin, response, and alert observation.
- `scoreboard.sv`: register readback and interrupt checks.
- `test_cases.sv` and `test_cases_part_NN.sv`: twelve directed tests (interrupts, FIFO_CTRL, FIFO_STATUS, TIMEOUT_CTRL, CTRL, OVRD, RDATA, VAL).
- `tb_top.sv`: top level; instantiates `uart`, generates the clock, applies reset, and runs all tests.

## Compile order
`tb_pkg.sv`, `tb_if.sv`, `driver.sv`, `monitor.sv`, `scoreboard.sv`, the `test_cases_part_NN.sv` files, `test_cases.sv`, `tb_top.sv` (top: `tb_top`), together with the DUT RTL and its packages.

## Lint
`verilator --lint-only --top-module tb_top -f <filelist>`

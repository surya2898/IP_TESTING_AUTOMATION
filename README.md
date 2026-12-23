# VEVERIFY

Veverify is an agentic system that automates hardware IP verification end to end. Give it an IP block's specification and RTL code: it summarizes the design, builds knowledge graphs, writes a verification test plan, generates a complete SystemVerilog testbench with test cases, lints and simulates it and reports the results.

We applied Veverify to [OpenTitan](https://github.com/lowRISC/opentitan), an open-source silicon root-of-trust project, to compare what the agent generates with what OpenTitan's engineers wrote by hand: the agent's test intents against OpenTitan's testpoints and the agent's SystemVerilog against OpenTitan's test sequences (vseqs). We ran the pipeline on three OpenTitan IPs:

| IP | Tests generated | Line / toggle / branch / expression coverage |
|---|---|---|
| [`uart`](uart/) | 12 | 81.5% / 60.6% / 68.8% / 57.2% |
| [`gpio`](gpio/) | 9 | 77.1% / 57.5% / 59.8% / 48.4% |
| [`keymgr`](keymgr/) | 10 | 70.8% / 61.2% / 69.0% / 57.3% |

From each IP we took one generated test and compared it with OpenTitan's human-written test for the same behaviour. The README has three sections:

1. [**Testpoint vs test intent**](#1-testpoint-vs-test-intent): what OpenTitan's test plan asks for, next to what Veverify planned.
2. [**Vseq vs generated SystemVerilog**](#2-vseq-vs-generated-systemverilog): OpenTitan's test code, next to the code Veverify wrote, step by step.
3. [**Fine-tuning the test-intent stage**](#3-fine-tuning-the-test-intent-stage): how a small fine-tuned model cuts the cost of running the agent.

**The pipeline.** Each IP folder holds one subfolder per stage:

| Stage | Output |
|---|---|
| 1. RTL parse | `1_rtl_summary` |
| 2. Spec summary | `2_spec_summary` |
| 3. Knowledge graphs | `3_knowledge_graph` |
| 4. Test intents | `4_verification_test_plan` |
| 5. SV testbench plan | `5_sv_testbench_plan` |
| 6. Testbench generation and lint | `6_generated_testbench` |
| 7. Simulation with coverage | `7_simulation_results` |

<details>
<summary>Files in each folder</summary>

```
<ip>/
├── 1_rtl_summary/             rtl_summary.json            modules, ports, parameters, port types
├── 2_spec_summary/            spec_summary.json           registers, interrupts, interfaces, data paths from the docs
├── 3_knowledge_graph/         KGforRegisters.json         graph built from doc/registers.md
│                              KGforInterface.json         graph built from doc/interfaces.md
├── 4_verification_test_plan/  verification_test_plan.json the test intents
├── 5_sv_testbench_plan/       sv_testbench_plan.json      DUT boundary, port types, one task per intent
├── 6_generated_testbench/     *.sv, tb_generation_result.json, lint log
└── 7_simulation_results/      simulation_summary.json, sim.log, coverage_summary.log
```

</details>

OpenTitan source referenced throughout: [lowRISC/opentitan @ `023bd59e`](https://github.com/lowRISC/opentitan/tree/023bd59e048508f665bb4de133a8c6976066ca13).

---

## 1. Testpoint vs test intent

OpenTitan's test plan lists **testpoints**: short descriptions, written by engineers, of what a test must do. Veverify writes a **test intent**, which lists the stimulus to apply and the checks to make. The test-intent stage does not see OpenTitan's test plan; it works from the RTL, the documentation and the knowledge graphs.

### Knowledge graphs

Veverify turns each IP's register and interface documentation into two knowledge graphs: one of registers and their fields and one of clocks, bus interfaces, signals, interrupts and alerts. The facts relevant to each test are passed to the later stages, so the generated tests use exact register layouts and real port names.

### 1.1 UART: `RDATA`

<table>
<tr>
<th width="50%">OpenTitan testpoint <code>smoke</code> (human written)</th>
<th width="50%">Veverify test intent for <code>RDATA</code> (agent generated)</th>
</tr>
<tr>
<td valign="top">

UART smoke test with few bytes transmitted and received asynchronously and in parallel with scoreboard checks … sequentially send one Rx byte, then immediately read from register and check it.

</td>
<td valign="top">

**Stimulus**
- Configure uart control registers to enable reception and make RDATA observable.
- Drive representative input data through the uart receive interface to cause RDATA to update.
- Perform read accesses to the RDATA register at offset 0x18 to observe the received data.

**Expected checks**
- RDATA register bits [7:0] reflect the received UART data correctly as per uart specification.
- RDATA register bits [31:8] remain reserved and read as zero.
- No unexpected error or invalid state is observed during RDATA register accesses.

</td>
</tr>
</table>

Sources: [`uart_testplan.hjson` L14](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/ip/uart/data/uart_testplan.hjson#L14) · [`uart/4_verification_test_plan/verification_test_plan.json`](uart/4_verification_test_plan/verification_test_plan.json)

**What this shows.** Both describe the same test: send a byte into the receiver, read it back from `RDATA` and check that it matches. The intent adds a check the testpoint does not state: the unused bits [31:8] must read as zero. The testpoint also runs transmission in parallel, which this intent does not cover.

### 1.2 GPIO: `MASKED_OUT_LOWER`

`MASKED_OUT_LOWER` changes only selected bits of the GPIO output: bits [31:16] are a mask and bits [15:0] are the data; only the output bits whose mask bit is 1 are updated.

<table>
<tr>
<th width="50%">OpenTitan testpoint <code>direct_and_masked_out</code> (human written)</th>
<th width="50%">Veverify test intent for <code>MASKED_OUT_LOWER</code> (agent generated)</th>
</tr>
<tr>
<td valign="top">

GPIO test that programs `DIRECT_OUT`, `DIRECT_OE`, `MASKED_OUT_LOWER`, `MASKED_OE_LOWER`, `MASKED_OUT_UPPER` and `MASKED_OE_UPPER` registers and checks their effect on GPIO pins as well as DATA_IN register value.

</td>
<td valign="top">

**Stimulus**
- Perform write operations on MASKED_OUT_LOWER register by setting the upper 16 bits (MASK) to selectively enable updates to DATA_OUT[15:0] bits and writing corresponding lower 16 bits (DATA) to update those bits.
- Perform read operations on MASKED_OUT_LOWER register and verify that the upper 16 bits read back as zero and the lower 16 bits reflect the current DATA_OUT[15:0] values.

**Expected checks**
- Verify that writing MASKED_OUT_LOWER updates only those DATA_OUT[15:0] bits where the corresponding MASK bit in upper 16 bits is set to 1.
- Confirm that bits in DATA_OUT[15:0] with MASK bit set to 0 remain unchanged after write.
- Check that reading MASKED_OUT_LOWER returns upper 16 bits as zero and lower 16 bits as current DATA_OUT[15:0].

</td>
</tr>
</table>

Sources: [`gpio_testplan.hjson` L32](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/top_earlgrey/ip_autogen/gpio/data/gpio_testplan.hjson#L32) · [`gpio/4_verification_test_plan/verification_test_plan.json`](gpio/4_verification_test_plan/verification_test_plan.json)

**What this shows.** The testpoint covers six registers including `MASKED_OUT_LOWER` and checks their effect on the GPIO pins and on `DATA_IN`. The intent covers one of those six registers and spells out what to check for it: only the bits with mask 1 change, the bits with mask 0 keep their value and a read returns zero in the upper half and `DATA_OUT[15:0]` in the lower half.

### 1.3 keymgr: `ERR_CODE`

<table>
<tr>
<th width="50%">OpenTitan testpoint <code>smoke</code> (human written)</th>
<th width="50%">Veverify test intent for <code>ERR_CODE</code> (agent generated, excerpt)</th>
</tr>
<tr>
<td valign="top">

Issue gen-id, gen-sw-output operation in each state, including invalid operations in states other than normal operating states … Check `err` and alert `recov_operation_err` are triggered after invalid operation.

</td>
<td valign="top">

**Stimulus**
- Drive stimulus that triggers an invalid operation to the key manager to set Err_Code_Invalid_Op.
- Read the ERR_CODE register after each stimulus to observe the corresponding field updates.

**Expected checks**
- ERR_CODE.Err_Code_Invalid_Op field is set to 1 when an invalid operation is issued to the key manager and clears on write-1-to-clear.
- ERR_CODE.Err_Code_Reserved bits remain unchanged and read as zero.

</td>
</tr>
</table>

Sources: [`keymgr_testplan.hjson` L17](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/ip/keymgr/data/keymgr_testplan.hjson#L17) · [`keymgr/4_verification_test_plan/verification_test_plan.json`](keymgr/4_verification_test_plan/verification_test_plan.json)

**What this shows.** Both ask for an invalid operation and a check that keymgr reports the error. The intent goes deeper into the error register: the invalid-operation bit must be set, the reserved bits must stay zero and writing 1 must clear the bit. The testpoint also asks for the `recov_operation_err` alert, which this intent does not mention.

---

## 2. Vseq vs generated SystemVerilog

For each IP, the table lines up OpenTitan's test code and the code Veverify generated, one step per row. Code in the tables is shortened for easy comparison; the full excerpts are in the collapsible block under each table.

### Typedef extraction

OpenTitan IPs use package-typed ports, such as the TL-UL bus struct `tlul_pkg::tl_h2d_t`. Veverify finds the package that defines each port type and passes the original `typedef` to the testbench stages, so the generated testbench uses the DUT's real types instead of guessing them. For example, from GPIO:

```systemverilog
// gpio_pkg::gpio_straps_t, from hw/top_earlgrey/ip_autogen/gpio/rtl/gpio_pkg.sv
typedef struct packed { logic valid; logic [31:0] data; } gpio_straps_t;
```

### 2.1 UART: `RDATA`

<table>
<tr>
<th width="50%">OpenTitan (human written)</th>
<th width="50%">Veverify (agent generated)</th>
</tr>
<tr><td colspan="2"><b>1. Send a byte on the RX line</b></td></tr>
<tr>
<td valign="top">

```systemverilog
`DV_CHECK_STD_RANDOMIZE_FATAL(rx_byte)
send_rx_byte(rx_byte);
```

</td>
<td valign="top">

```systemverilog
// vals = A5, 3C, FF
send_byte(vals[k], 32);
```

</td>
</tr>
<tr><td colspan="2"><b>2. Wait until the byte has arrived</b></td></tr>
<tr>
<td valign="top">

```systemverilog
spinwait_rxidle();
```

</td>
<td valign="top">

```systemverilog
while (polls < 20) begin  // STATUS[5] = RXEMPTY
  tl_xfer(1'b0, tb_pkg::UART_STATUS_OFFSET,
          32'h0, rd, err);
  if (!rd[5]) break;
  ...
end
```

</td>
</tr>
<tr><td colspan="2"><b>3. Read RDATA</b></td></tr>
<tr>
<td valign="top">

```systemverilog
csr_rd(.ptr(ral.rdata), .value(dut_rdata));
```

</td>
<td valign="top">

```systemverilog
tl_xfer(1'b0, tb_pkg::UART_RDATA_OFFSET,
        32'h0, rd, err);
```

</td>
</tr>
<tr><td colspan="2"><b>4. Check the data</b></td></tr>
<tr>
<td valign="top">

```systemverilog
// 32-bit compare, so bits [31:8] must be 0
`DV_CHECK_EQ(rx_byte, dut_rdata)
```

</td>
<td valign="top">

```systemverilog
if (rd[7:0]  !== vals[k]) ...  // fail
if (rd[31:8] !== 24'h0)   ...  // fail
```

</td>
</tr>
</table>

Result in simulation: **PASS**.

**The difference.** OpenTitan sends random bytes; Veverify sends three fixed bytes.

<details>
<summary>Full code</summary>

**OpenTitan sequence**: [`uart_smoke_vseq.sv` L52–63](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/ip/uart/dv/env/seq_lib/uart_smoke_vseq.sv#L52-L63)

```systemverilog
virtual task process_rx();
  for (int j = 1; j <= num_rx_bytes; j++) begin
    byte rx_byte;
    bit [TL_DW-1:0] dut_rdata;
    `DV_CHECK_STD_RANDOMIZE_FATAL(rx_byte)
    send_rx_byte(rx_byte);
    spinwait_rxidle();
    csr_rd(.ptr(ral.rdata), .value(dut_rdata));
    if (!cfg.under_reset) `DV_CHECK_EQ(rx_byte, dut_rdata)
  end
endtask : process_rx
```

The scoreboard also predicts the RDATA value from the bytes its monitor saw on the RX line: [`uart_scoreboard.sv` L452–467](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/ip/uart/dv/env/uart_scoreboard.sv#L452-L467).

**Veverify**: [`uart/6_generated_testbench/test_cases_part_11.sv` L52–132](uart/6_generated_testbench/test_cases_part_11.sv#L52-L132) (excerpt)

```systemverilog
// Enable RX, NCO=0x8000 (32 clocks per bit)
tl_xfer(1'b1, tb_pkg::UART_CTRL_OFFSET, 32'h8000_0002, rd, err);

for (int k = 0; k < 3; k++) begin                    // vals = A5, 3C, FF
  send_byte(vals[k], 32);
  polls = 0;
  while (polls < 20) begin                           // wait until RX FIFO is not empty
    tl_xfer(1'b0, tb_pkg::UART_STATUS_OFFSET, 32'h0, rd, err);
    if (!rd[5]) break;
    polls++;
    repeat (16) @(posedge vif.clk_i);
  end
  tl_xfer(1'b0, tb_pkg::UART_RDATA_OFFSET, 32'h0, rd, err);
  if (rd[7:0]  !== vals[k]) begin ok = 1'b0; reason = "rdata_mismatch";         end
  if (rd[31:8] !== 24'h0)   begin ok = 1'b0; reason = "rdata_reserved_nonzero"; end
  if (err)                  begin ok = 1'b0; reason = "rdata_read_error";       end
end
```

</details>

### 2.2 GPIO: `MASKED_OUT_LOWER`

<table>
<tr>
<th width="50%">OpenTitan (human written)</th>
<th width="50%">Veverify (agent generated)</th>
</tr>
<tr><td colspan="2"><b>1. Write <code>MASKED_OUT_LOWER</code></b></td></tr>
<tr>
<td valign="top">

```systemverilog
// random mask + data
`DV_CHECK_RANDOMIZE_FATAL(ral.masked_out_lower)
csr_update(ral.masked_out_lower);
```

</td>
<td valign="top">

```systemverilog
vals[0] = 32'hFFFF_A5A5;  // full mask
vals[1] = 32'h00FF_0F0F;  // partial mask
vals[2] = 32'h0000_FFFF;  // zero mask
vals[3] = 32'hF00F_5AC3;  // mixed
bus_wr(GPIO_MASKED_OUT_LOWER_OFFSET, wv);
```

</td>
</tr>
<tr><td colspan="2"><b>2. Only bits with mask = 1 are written</b></td></tr>
<tr>
<td valign="top">

```systemverilog
if (masked_out_lower_mask[pin_idx] == 1'b1) begin
  data_out[pin_idx] = data[pin_idx];
end
```

</td>
<td valign="top">

```systemverilog
exp_out[15:0] = (exp_out[15:0] & ~wv[31:16])
              | (wv[15:0] & wv[31:16]);
```

</td>
</tr>
<tr><td colspan="2"><b>3. Check <code>DIRECT_OUT</code></b></td></tr>
<tr>
<td valign="top">

```systemverilog
void'(ral.direct_out.predict(.value(data_out),
                             .kind(UVM_PREDICT_WRITE)));
// every read is compared with the prediction
`DV_CHECK_EQ(csr.get_mirrored_value(), item.d_data)
```

</td>
<td valign="top">

```systemverilog
bus_rd(GPIO_DIRECT_OUT_OFFSET, rd);
if (rd !== exp_out) ...  // fail
```

</td>
</tr>
<tr><td colspan="2"><b>4. Check the read-back of <code>MASKED_OUT_LOWER</code></b></td></tr>
<tr>
<td valign="top">

```systemverilog
csr_rd(.ptr(ral.masked_out_lower), .value(csr_val));
// predicted read value: {16'h0, data_out[15:0]}
```

</td>
<td valign="top">

```systemverilog
bus_rd(GPIO_MASKED_OUT_LOWER_OFFSET, rd);
if (rd !== {16'h0, exp_out[15:0]}) ...  // fail
```

</td>
</tr>
</table>

Result in simulation: **PASS**.

**The difference.** OpenTitan writes random values; Veverify writes four fixed values.

<details>
<summary>Full code</summary>

**OpenTitan sequences**: the write in [`gpio_random_dout_din_vseq.sv` L72–73](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/top_earlgrey/ip_autogen/gpio/dv/env/seq_lib/gpio_random_dout_din_vseq.sv#L72-L73), the read-back in [`gpio_dout_din_regs_random_rw_vseq.sv` L79](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/top_earlgrey/ip_autogen/gpio/dv/env/seq_lib/gpio_dout_din_regs_random_rw_vseq.sv#L79)

```systemverilog
`DV_CHECK_RANDOMIZE_FATAL(ral.masked_out_lower)       // random mask + data
csr_update(ral.masked_out_lower);
...
csr_rd(.ptr(ral.masked_out_lower), .value(csr_val));  // checked by the scoreboard
```

**OpenTitan scoreboard**: [`gpio_scoreboard.sv`](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/top_earlgrey/ip_autogen/gpio/dv/env/gpio_scoreboard.sv#L417-L428)

```systemverilog
// L417-428: masked write, only bits with mask=1 take the new data
for (uint pin_idx = 0; pin_idx < ral.masked_out_lower.mask.get_n_bits(); pin_idx++) begin
  if (masked_out_lower_mask[pin_idx] == 1'b1) begin
    data_out[pin_idx] = data[pin_idx];
  end
end
update_gpio_out_regs();

// L755-767 (update_gpio_out_regs): DIRECT_OUT mirrors data_out; read-back of
// MASKED_OUT_LOWER is predicted as {16'h0, data_out[15:0]}
void'(ral.direct_out.predict(.value(data_out), .kind(UVM_PREDICT_WRITE)));
data = data_out;
for (uint idx = ral.masked_out_lower.data.get_n_bits(); idx < `UVM_REG_DATA_WIDTH; idx++) begin
  data[idx] = 1'b0;
end
void'(ral.masked_out_lower.data.predict(.value(data), .kind(UVM_PREDICT_WRITE)));

// L216: every register read is compared with the prediction
`DV_CHECK_EQ(csr.get_mirrored_value(), item.d_data)
// L589: GPIO pins are compared with the predicted output
`DV_CHECK_CASE_EQ(pred_val_gpio_pins, cfg.gpio_vif.pins)
```

**Veverify**: [`gpio/6_generated_testbench/test_cases_part_08.sv` L65–136](gpio/6_generated_testbench/test_cases_part_08.sv#L65-L136) (excerpt)

```systemverilog
// Seed upper half through DIRECT_OUT, lower half zero.
bus_wr(GPIO_DIRECT_OUT_OFFSET, 32'h1234_0000);
exp_out = 32'h1234_0000;

vals[0] = 32'hFFFF_A5A5;   // all 16 bits masked
vals[1] = 32'h00FF_0F0F;   // partial mask
vals[2] = 32'h0000_FFFF;   // mask = 0: nothing may change
vals[3] = 32'hF00F_5AC3;   // mixed
for (i = 0; i < 4; i++) begin
  wv = vals[i];
  bus_wr(GPIO_MASKED_OUT_LOWER_OFFSET, wv);
  exp_out[15:0] = (exp_out[15:0] & ~wv[31:16]) | (wv[15:0] & wv[31:16]);
  bus_rd(GPIO_MASKED_OUT_LOWER_OFFSET, rd);
  if (rd !== {16'h0, exp_out[15:0]}) begin errs++; reason = "masked_lower_readback"; end
  bus_rd(GPIO_DIRECT_OUT_OFFSET, rd);
  if (rd !== exp_out)                begin errs++; reason = "direct_out_mismatch";   end
  repeat (2) @(posedge vif.clk_i);
  if (vif.cio_gpio_o !== exp_out)    begin errs++; reason = "cio_gpio_o_mismatch";   end
end

// Drive inputs; output data must be unaffected.
vif.cio_gpio_i = 32'hDEAD_BEEF;
repeat (4) @(posedge vif.clk_i);
bus_rd(GPIO_MASKED_OUT_LOWER_OFFSET, rd);
if (rd !== {16'h0, exp_out[15:0]}) begin errs++; reason = "readback_after_input"; end
if (vif.cio_gpio_o !== exp_out)    begin errs++; reason = "pin_after_input";      end
```

</details>

### 2.3 keymgr: `ERR_CODE`

<table>
<tr>
<th width="50%">OpenTitan (human written)</th>
<th width="50%">Veverify (agent generated)</th>
</tr>
<tr><td colspan="2"><b>1. Issue an invalid operation in the reset state</b></td></tr>
<tr>
<td valign="top">

```systemverilog
repeat ($urandom_range(1, 5)) begin
  keymgr_invalid_op_at_reset_state();
end
```

</td>
<td valign="top">

```systemverilog
ctrl = make_control(OP_GENERATE_SW_OUTPUT,
                    CDI_SEALING, DEST_NONE);
tl_wr(CONTROL_SHADOWED_OFFSET, ctrl); // shadowed:
tl_wr(CONTROL_SHADOWED_OFFSET, ctrl); // write twice
tl_wr(START_OFFSET, 32'h1);
```

</td>
</tr>
<tr><td colspan="2"><b>2. The invalid-operation bit of <code>ERR_CODE</code> is set</b></td></tr>
<tr>
<td valign="top">

```systemverilog
// predict: reset state + not advance, bit 0 = 1
void'(ral.err_code.predict(err));
...
// compare on every ERR_CODE read
err_code = `gmv(ral.err_code);
`DV_CHECK_EQ(item.d_data[keymgr_pkg::ErrInvalidOp],
             err_code[keymgr_pkg::ErrInvalidOp])
```

</td>
<td valign="top">

```systemverilog
tl_rd(ERR_CODE_OFFSET, rd);
if (ok && rd[0] !== 1'b1) ...  // fail
```

</td>
</tr>
<tr><td colspan="2"><b>3. Reserved bits read as zero</b></td></tr>
<tr>
<td valign="top">

Not checked: the scoreboard checks only the error bits of `ERR_CODE`.

</td>
<td valign="top">

```systemverilog
if ((rd & ~ERR_CODE_RESET_MASK) !== 32'h0) ...  // fail
```

</td>
</tr>
<tr><td colspan="2"><b>4. Writing 1 clears <code>ERR_CODE</code></b></td></tr>
<tr>
<td valign="top">

```systemverilog
csr_rd(.ptr(ral.err_code), .value(rd_val));
if (rd_val != 0) begin
  csr_wr(.ptr(ral.err_code), .value(rd_val));
end
```

</td>
<td valign="top">

```systemverilog
tl_wr(ERR_CODE_OFFSET, 32'h1);  // write-1-to-clear
tl_rd(ERR_CODE_OFFSET, rd);
if (rd[0] !== 1'b0) ...  // fail
```

</td>
</tr>
<tr><td colspan="2"><b>5. Alert <code>recov_operation_err</code> and the <code>op_done</code> interrupt</b></td></tr>
<tr>
<td valign="top">The alert is checked by the scoreboard; the interrupt is checked in <code>wait_op_done()</code>.</td>
<td valign="top">Not checked.</td>
</tr>
</table>

Result in simulation: **PASS**.

**The difference.** Both trigger the same error and check the same bit. OpenTitan also checks the alert and the `op_done` interrupt; Veverify also checks the reserved bits and that the bit clears.

<details>
<summary>Full code</summary>

**OpenTitan sequence**: [`keymgr_base_vseq.sv`](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/ip/keymgr/dv/env/seq_lib/keymgr_base_vseq.sv#L84-L89): `keymgr_init()`, run at the start of `smoke` and `random`, issues invalid operations in the reset state, then reads and clears ERR_CODE

```systemverilog
// L84-89: any operation except advance in StReset is an invalid operation
virtual task keymgr_init();
  if (do_op_before_init) begin
    repeat ($urandom_range(1, 5)) begin
      keymgr_invalid_op_at_reset_state();     // L302: keymgr_operations(.advance_state(0))
    end
  end
  ...
// L206-210: check err_code in scb and clear err_code
csr_rd(.ptr(ral.err_code), .value(rd_val));
if (rd_val != 0) begin
  csr_wr(.ptr(ral.err_code), .value(rd_val));
end
```

**OpenTitan scoreboard**: the prediction in [`keymgr_scoreboard.sv` L856-858](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/ip/keymgr/dv/env/keymgr_scoreboard.sv#L856-L858), the comparison in [L504-512](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/hw/ip/keymgr/dv/env/keymgr_scoreboard.sv#L504-L512)

```systemverilog
// L894, L908-910: in the reset state, any operation except advance sets INVALID_OP
err_code[keymgr_pkg::ErrInvalidOp] = get_invalid_op() | get_fault_err();

// L856-858: the expected ERR_CODE is stored in the register model
bit [TL_DW-1:0] err = get_err_code();
void'(ral.err_code.predict(err));

// L504-512: on every ERR_CODE read, the real INVALID_OP bit is compared with the expected one
"err_code": begin
  ...
  bit [TL_DW-1:0] err_code = `gmv(ral.err_code);
  `DV_CHECK_EQ(item.d_data[keymgr_pkg::ErrInvalidOp],
               err_code[keymgr_pkg::ErrInvalidOp])
```

**Veverify**: [`keymgr/6_generated_testbench/test_cases_part_04.sv` L73–161](keymgr/6_generated_testbench/test_cases_part_04.sv#L73-L161) (excerpt)

```systemverilog
do_reset();
tl_rd(ERR_CODE_OFFSET, rd);
if (rd !== ERR_CODE_RESET_DEFAULT) begin ok = 1'b0; reason = "err_code_reset_value"; end

// Invalid operation: generate SW output while still in Reset state
ctrl = make_control(OP_GENERATE_SW_OUTPUT, CDI_SEALING, DEST_NONE);
tl_wr(CONTROL_SHADOWED_OFFSET, ctrl);       // shadowed register: written twice
tl_wr(CONTROL_SHADOWED_OFFSET, ctrl);
tl_wr(START_OFFSET, 32'h1);
repeat (50) @(posedge vif.clk_i);
tl_rd(ERR_CODE_OFFSET, rd);
if ((rd & ~ERR_CODE_RESET_MASK) !== 32'h0) begin ok = 1'b0; reason = "err_code_reserved_nonzero_after_invalid_op"; end
if (ok && rd[0] !== 1'b1)                  begin ok = 1'b0; reason = "invalid_op_not_set"; end
...
tl_wr(ERR_CODE_OFFSET, 32'h1);              // write-1-to-clear
tl_rd(ERR_CODE_OFFSET, rd);
if (rd[0] !== 1'b0) begin ok = 1'b0; reason = "invalid_op_not_cleared"; end
```

</details>

---

## 3. Fine-tuning the test-intent stage

Because Veverify is an agentic system, every stage calls a language model and every call consumes tokens and adds cost. Across a full IP and across many IPs, this quickly adds up.

To reduce token usage and reach maximum quality, we fine-tuned a small open model, Qwen2.5-1.5B-Instruct, for the test-intent stage, training it on test intents produced by GPT-4.1 mini. We then compared the fine-tuned model with various other models, open and hosted, on one IP, keymgr (30 tests).

| Model | Total tokens (for 1 IP) | Precision | Recall | F1 score | Cost (1 IP) | Cost for 15,000 tests |
|---|---|---|---|---|---|---|
| **Fine-tuned Qwen 1.5B** | **84,402** | **0.888** | **0.895** | **0.890** | **$0** | **$0** |
| GPT-4o mini | 82,915 | 0.844 | 0.823 | 0.829 | $0.015090 | $7.545 |
| Qwen 3B | 83,539 | 0.806 | 0.783 | 0.791 | $0 | $0 |
| GPT-5 nano | 94,772* | 0.753 | 0.759 | 0.752 | $0.010962 | $5.481 |
| Base Qwen 1.5B | 83,750 | 0.627 | 0.618 | 0.616 | $0 | $0 |

\* Includes 9,472 reasoning tokens.

![Total tokens vs F1 score](images/finetune_tokens_vs_f1.png)

---

OpenTitan code quoted in this README is © lowRISC contributors, licensed under the Apache License 2.0 ([LICENSE](https://github.com/lowRISC/opentitan/blob/023bd59e048508f665bb4de133a8c6976066ca13/LICENSE)).

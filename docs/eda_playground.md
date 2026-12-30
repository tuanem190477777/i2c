# Running on EDA Playground

## Settings

Use these selections in the left settings panel:

| Setting | Value |
|---|---|
| Testbench + Design | SystemVerilog/SystemVerilog |
| UVM/OVM | UVM 1.2 |
| Simulator | Aldec Riviera-PRO, or another simulator with UVM 1.2 |
| Top entity | `i2c_master_tb` |
| Open EPWave after run | Enabled |

Riviera-PRO is the preferred free choice for this project because the
testbench uses UVM classes and SystemVerilog assertions.

## Upload files

Extract the ZIP first. In EDA Playground, use the `+` button beside the tabs
to upload the files. Put the RTL in the Design pane:

```text
rtl/i2c_master.sv
```

Paste `scripts/eda_testbench.sv` into `testbench.sv`. Then upload the files of
`tb/` and its four subfolders (`agent/`, `sequences/`, `env/`, `tests/`) as
extra tabs of the Testbench pane. Playground keeps all files in one folder, and
the packages include their files by name, so no edit is needed.
`scripts/eda_testbench.sv` compiles them in the right order. The top module is
`i2c_master_tb`.

## Run options

In the run/compile options field, enter:

```text
+UVM_TESTNAME=i2c_smoke_test +SEED=20260819
```

Then click **Run**. For the other tests, change only the test name:

```text
+UVM_TESTNAME=i2c_nack_test +SEED=20260820
+UVM_TESTNAME=i2c_stretch_test +SEED=20260821
+UVM_TESTNAME=i2c_random_test +SEED=20260822
```

Expected successful output includes:

```text
I2C_SCOREBOARD_PASS
UVM_ERROR :    0
```

The `$dumpfile`/`$dumpvars` block in the top testbench creates
`i2c_master.vcd`; with **Open EPWave after run** enabled, the waveform viewer
opens automatically after the simulation.

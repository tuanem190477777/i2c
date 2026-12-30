# I2C Master Controller Verification

SystemVerilog/UVM verification project for a single-byte I2C master controller.
The project targets the protocol corner cases that are not covered by a simple
register-bus testbench: open-drain signaling, ACK/NACK handling, repeated
transactions, clock stretching, reset behavior, and read/write ordering.

## Project scope

The DUT accepts one host command at a time:

```text
START -> 7-bit address + R/W -> ACK -> one data byte -> ACK/NACK -> STOP
```

Implemented components:

- Parameterized synthesizable I2C master RTL with a programmable clock divider.
- Open-drain SDA/SCL interface; a released line resolves high through the
  interface pull-up model.
- SystemVerilog I2C slave bus-functional model with configurable address,
  read data, NACK injection, and clock stretching.
- UVM sequencer, driver, monitor, scoreboard, coverage collector, and smoke /
  negative / randomized sequences.
- Protocol assertions for host handshaking, transaction completion, and
  open-drain behavior, plus line-level START/STOP coverage.
- Reproducible Xcelium run script with a `SEED` plusarg.

## Directory layout

```text
rtl/      I2C master RTL
tb/       interface, slave BFM, assertions, top, simple non-UVM smoke test
  agent/      item, sequencer, driver, monitor, agent
  sequences/  smoke, NACK, stretch and random sequences
  env/        scoreboard, coverage, environment
  tests/      base test and the four tests
docs/     verification plan and coverage goals
scripts/  Xcelium run helper
tests/    lightweight structural checks
results/  local simulation output directory
```

## Run with Cadence Xcelium

From the project root:

```bash
bash scripts/run_xrun.sh smoke SEED=20260819
bash scripts/run_xrun.sh nack SEED=20260820
bash scripts/run_xrun.sh random SEED=20260821
```

The script passes the test selection as `+UVM_TESTNAME=...` and writes the
transcript under `results/`. Available tests are:

| Test | Purpose |
|---|---|
| `i2c_smoke_test` | One write and one read transaction with a normal ACK path |
| `i2c_nack_test` | Address NACK and data NACK handling |
| `i2c_stretch_test` | Slave-held SCL low during an active transaction |
| `i2c_random_test` | Seeded mixed read/write traffic with protocol corner cases |

## Expected verification evidence

The project is considered complete for a regression seed when:

1. The UVM report contains zero scoreboard errors.
2. No assertion fails.
3. The test prints `I2C_SCOREBOARD_PASS` and `UVM_ERROR : 0`.
4. The functional coverage report contains hits for read/write, ACK/NACK,
   clock stretching, address variation, and the read/write × ACK outcome cross.

## Results

Cadence Xcelium 25.03 with UVM 1.2 on EDA Playground, default seed, 2026-12-30:

| Test | Transactions | Result |
|---|---:|---|
| `i2c_smoke_test` | 2 | PASS, 0 errors |
| `i2c_nack_test` | 2 | PASS, 0 errors |
| `i2c_stretch_test` | 2 | PASS, 0 errors |
| `i2c_random_test` | 30 | PASS, 0 errors, functional coverage 100% |

## Run on EDA Playground

For the browser-based version, select SystemVerilog/SystemVerilog, UVM 1.2,
and a UVM-capable simulator such as Cadence Xcelium. Upload the RTL to the
Design pane and the testbench files to the Testbench pane, then use
`+UVM_TESTNAME=i2c_smoke_test +SEED=20260819` as the run option. The complete
file order and waveform setup are in `docs/eda_playground.md`.

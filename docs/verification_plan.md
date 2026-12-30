# I2C Master Verification Plan

## 1. DUT summary

The DUT is a single-byte I2C master. A host command supplies a 7-bit slave
address, a read/write direction, and one write byte. The controller generates
the I2C transaction on open-drain `SCL` and `SDA` lines and returns `done`,
`ack_error`, and a read byte to the host.

The intended bus timing is Standard-mode compatible at the behavioral level:
the master changes SDA while SCL is low, releases SCL for the high phase, and
waits for the resolved SCL line to become high so a slave can stretch the clock.

## 2. Verification objectives

| ID | Objective | Check mechanism |
|---|---|---|
| F-01 | Accept one command only while idle | Driver + handshake SVA |
| F-02 | Generate a legal START and STOP | Slave BFM + line coverage |
| F-03 | Transmit the correct address and R/W bit | Slave BFM decode |
| F-04 | Complete a write transaction in order | BFM capture + scoreboard |
| F-05 | Complete a read transaction in order | Scoreboard read-data compare |
| F-06 | Detect address and data NACK | Negative tests + `ack_error` check |
| F-07 | Wait for a stretched SCL high phase | Stretch test + BFM timeout guard |
| F-08 | Keep SDA/SCL open-drain safe | Open-drain SVA |
| F-09 | Recover cleanly from reset while idle | Reset sequence + assertions |
| F-10 | Exercise seeded randomized traffic | Random sequence + coverage |

## 3. Test matrix

| Test | Read | Write | ACK | NACK | Stretch | Reset |
|---|---:|---:|---:|---:|---:|---:|
| `i2c_smoke_test` | 1 | 1 | 1 | 0 | 0 | 1 |
| `i2c_nack_test` | 0 | 2 | 0 | 2 | 0 | 1 |
| `i2c_stretch_test` | 1 | 1 | 2 | 0 | 2 | 1 |
| `i2c_random_test` | random | random | random | periodic | periodic | 1 |

## 4. Scoreboard model

The command monitor records the accepted host command and the completion
response. For a write, the scoreboard compares the byte captured by the slave
BFM with the command byte. For a read, it compares the DUT response with the
configured slave byte. The expected NACK outcome is carried with each sequence
item so negative tests remain self-checking.

## 5. Assertions and coverage

Assertions cover:

- `cmd_valid` is not accepted while the master is busy.
- `done` is a completion pulse following an active command.
- A low-driving open-drain enable always resolves its line low.
- START, STOP, NACK, and clock-stretching situations are coverable.

Functional coverage covers read/write direction, ACK/NACK outcome, address
variation, clock-stretching enable, and the direction × ACK outcome cross.

## 6. Exit criteria

- Zero scoreboard mismatches for every checked seed.
- Zero assertion failures.
- All planned coverage bins hit, or an explicit waiver is documented.
- At least three different seeds for the randomized test.
- Final report includes simulator version, command line, seed, test name, and
  pass/fail status.

## 7. Known limits

This project verifies a single-byte master transaction and a single configured
slave. It does not claim multi-master arbitration, 10-bit addressing, or DMA
throughput coverage. Those are natural extensions if a larger I2C controller is
used as the DUT.

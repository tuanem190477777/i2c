#!/usr/bin/env python3
"""Lightweight source-tree checks for environments without a simulator."""

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
REQUIRED = [
    "README.md",
    "docs/verification_plan.md",
    "filelist.f",
    "rtl/i2c_master.sv",
    "tb/i2c_if.sv",
    "tb/i2c_slave_bfm.sv",
    "tb/i2c_sva.sv",
    "tb/agent/i2c_agent_pkg.sv",
    "tb/sequences/i2c_seq_pkg.sv",
    "tb/env/i2c_env_pkg.sv",
    "tb/tests/i2c_test_pkg.sv",
    "tb/i2c_master_tb.sv",
    "scripts/run_xrun.sh",
]


def require(text: str, marker: str, path: Path) -> None:
    if marker not in text:
        raise SystemExit(f"missing marker {marker!r} in {path}")


for rel in REQUIRED:
    path = ROOT / rel
    if not path.is_file() or path.stat().st_size == 0:
        raise SystemExit(f"missing or empty required file: {rel}")

rtl = (ROOT / "rtl/i2c_master.sv").read_text()
pkg = "".join(p.read_text() for p in sorted((ROOT / "tb").rglob("*.svh")))
sva = (ROOT / "tb/i2c_sva.sv").read_text()
bfm = (ROOT / "tb/i2c_slave_bfm.sv").read_text()

for marker in ("module i2c_master", "ST_START_A", "ST_STOP_RELEASE", "scl_oe", "sda_oe"):
    require(rtl, marker, ROOT / "rtl/i2c_master.sv")
for marker in ("uvm_driver", "uvm_monitor", "uvm_scoreboard", "covergroup", "i2c_random_test"):
    require(pkg, marker, ROOT / "tb")
for marker in ("assert property", "cover property", "ap_scl_open_drain"):
    require(sva, marker, ROOT / "tb/i2c_sva.sv")
for marker in ("handle_transaction", "maybe_stretch", "respond_ack"):
    require(bfm, marker, ROOT / "tb/i2c_slave_bfm.sv")

print(f"STATIC_CHECK_PASS files={len(REQUIRED)}")

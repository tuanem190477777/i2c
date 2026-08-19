#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_KIND="${1:-smoke}"
SEED="20260819"

for arg in "$@"; do
  case "$arg" in
    SEED=*) SEED="${arg#SEED=}" ;;
  esac
done

case "$TEST_KIND" in
  smoke)   UVM_TEST="i2c_smoke_test" ;;
  nack)    UVM_TEST="i2c_nack_test" ;;
  stretch) UVM_TEST="i2c_stretch_test" ;;
  random)  UVM_TEST="i2c_random_test" ;;
  *)
    echo "Usage: $0 {smoke|nack|stretch|random} [SEED=<integer>]" >&2
    exit 2
    ;;
esac

if ! command -v xrun >/dev/null 2>&1; then
  echo "xrun was not found. Load the Cadence Xcelium environment first." >&2
  exit 127
fi

mkdir -p "$PROJECT_DIR/results"
LOG="$PROJECT_DIR/results/${TEST_KIND}_${SEED}.log"

cd "$PROJECT_DIR"
xrun -64bit \
  -sv \
  -uvm \
  -timescale 1ns/1ps \
  -access +rwc \
  -coverage all \
  -covoverwrite \
  -seed "$SEED" \
  -f filelist.f \
  +UVM_TESTNAME="$UVM_TEST" \
  +SEED="$SEED" \
  -l "$LOG"

echo "I2C_XRUN_COMPLETE test=$UVM_TEST seed=$SEED log=$LOG"

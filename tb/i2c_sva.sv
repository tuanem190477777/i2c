module i2c_sva (
  input logic clk,
  input logic rst_n,
  input logic cmd_valid,
  input logic cmd_ready,
  input logic busy,
  input logic done,
  input logic ack_error,
  input logic scl,
  input logic sda,
  input logic master_scl_oe,
  input logic master_sda_oe,
  input logic slave_stretch_enable,
  input logic slave_scl_oe
);

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // Host-side handshake checks.
  ap_cmd_is_not_accepted_while_busy:
    assert property (@(posedge clk) disable iff (!rst_n)
      busy |-> !cmd_ready)
      else `uvm_error("SVA", "ap_cmd_is_not_accepted_while_busy")

  ap_valid_while_busy_is_blocked:
    assert property (@(posedge clk) disable iff (!rst_n)
      (cmd_valid && !cmd_ready) |-> busy)
      else `uvm_error("SVA", "ap_valid_while_busy_is_blocked")

  ap_accept_starts_transaction:
    assert property (@(posedge clk) disable iff (!rst_n)
      (cmd_valid && cmd_ready) |=> busy)
      else `uvm_error("SVA", "ap_accept_starts_transaction")

  ap_done_has_busy_history:
    assert property (@(posedge clk) disable iff (!rst_n)
      done |-> $past(busy))
      else `uvm_error("SVA", "ap_done_has_busy_history")

  ap_done_is_single_cycle:
    assert property (@(posedge clk) disable iff (!rst_n)
      done |=> !done)
      else `uvm_error("SVA", "ap_done_is_single_cycle")

  // A low-driving open-drain enable must never resolve its bus line high.
  ap_scl_open_drain:
    assert property (@(posedge clk) disable iff (!rst_n)
      master_scl_oe |-> (scl === 1'b0))
      else `uvm_error("SVA", "ap_scl_open_drain")

  ap_sda_open_drain:
    assert property (@(posedge clk) disable iff (!rst_n)
      master_sda_oe |-> (sda === 1'b0))
      else `uvm_error("SVA", "ap_sda_open_drain")

  // Protocol events and negative paths are explicit coverage targets.
  cp_start_condition:
    cover property (@(negedge sda) disable iff (!rst_n)
      (scl === 1'b1));

  cp_stop_condition:
    cover property (@(posedge sda) disable iff (!rst_n)
      (scl === 1'b1));

  cp_nack_response:
    cover property (@(posedge clk) disable iff (!rst_n)
      ack_error);

  cp_clock_stretch:
    cover property (@(posedge clk) disable iff (!rst_n)
      slave_stretch_enable && slave_scl_oe);

endmodule

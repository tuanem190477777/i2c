`timescale 1ns/1ps

module i2c_master_tb;

  import uvm_pkg::*;
  import i2c_test_pkg::*;

  logic clk;
  i2c_if vif(clk);

  always #5 clk = ~clk;

  i2c_master #(
    .CLK_DIV(4)
  ) dut (
    .clk       (vif.clk),
    .rst_n     (vif.rst_n),
    .cmd_valid (vif.cmd_valid),
    .cmd_read  (vif.cmd_read),
    .cmd_addr  (vif.cmd_addr),
    .cmd_wdata (vif.cmd_wdata),
    .cmd_rdata (vif.cmd_rdata),
    .cmd_ready (vif.cmd_ready),
    .busy      (vif.busy),
    .done      (vif.done),
    .ack_error (vif.ack_error),
    .scl_i     (vif.scl),
    .sda_i     (vif.sda),
    .scl_oe    (vif.master_scl_oe),
    .sda_oe    (vif.master_sda_oe)
  );

  i2c_slave_bfm #(
    .DEFAULT_ADDR(7'h50)
  ) slave_bfm (
    .clk                  (vif.clk),
    .rst_n                (vif.rst_n),
    .enable               (vif.slave_enable),
    .slave_addr_cfg       (vif.slave_addr_cfg),
    .slave_read_data_cfg  (vif.slave_read_data_cfg),
    .slave_nack_address   (vif.slave_nack_address),
    .slave_nack_data      (vif.slave_nack_data),
    .slave_stretch_enable (vif.slave_stretch_enable),
    .slave_stretch_cycles (vif.slave_stretch_cycles),
    .scl                  (vif.scl),
    .sda                  (vif.sda),
    .scl_oe               (vif.slave_scl_oe),
    .sda_oe               (vif.slave_sda_oe),
    .slave_write_data     (vif.slave_write_data),
    .slave_write_valid    (vif.slave_write_valid),
    .slave_active         (vif.slave_active)
  );

  i2c_sva protocol_sva (
    .clk                  (vif.clk),
    .rst_n                (vif.rst_n),
    .cmd_valid            (vif.cmd_valid),
    .cmd_ready            (vif.cmd_ready),
    .busy                 (vif.busy),
    .done                 (vif.done),
    .ack_error            (vif.ack_error),
    .scl                  (vif.scl),
    .sda                  (vif.sda),
    .master_scl_oe        (vif.master_scl_oe),
    .master_sda_oe        (vif.master_sda_oe),
    .slave_stretch_enable (vif.slave_stretch_enable),
    .slave_scl_oe         (vif.slave_scl_oe)
  );

  initial begin
    clk = 1'b0;
    vif.rst_n                = 1'b0;
    vif.cmd_valid            = 1'b0;
    vif.cmd_read             = 1'b0;
    vif.cmd_addr             = 7'h00;
    vif.cmd_wdata            = 8'h00;
    vif.slave_enable         = 1'b1;
    vif.slave_addr_cfg       = 7'h50;
    vif.slave_read_data_cfg  = 8'h00;
    vif.slave_nack_address   = 1'b0;
    vif.slave_nack_data      = 1'b0;
    vif.slave_stretch_enable = 1'b0;
    vif.slave_stretch_cycles = 0;

    repeat (5) @(posedge vif.clk);
    vif.rst_n = 1'b1;
  end

  initial begin
    uvm_config_db#(virtual i2c_if)::set(null, "*", "vif", vif);
    run_test();
  end

  // EDA Playground/EPWave waveform dump.
  initial begin
    $dumpfile("i2c_master.vcd");
    $dumpvars(0, i2c_master_tb);
  end

endmodule

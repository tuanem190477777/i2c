`timescale 1ns/1ps

// Browser-compatible smoke test for the public EDA Playground Riviera-PRO
// license. The full UVM environment remains in i2c_pkg.sv; this test uses
// the same DUT and slave BFM without UVM classes.
`include "i2c_if.sv"
`include "i2c_slave_bfm.sv"

module i2c_eda_smoke_tb;

  logic clk;
  i2c_if vif(clk);

  int unsigned total_checks;
  int unsigned errors;
  bit seen_write;
  bit seen_read;
  bit seen_nack;
  bit seen_stretch;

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

  task automatic issue_command(
    input bit       read_i,
    input logic [6:0] addr_i,
    input logic [7:0] write_data_i,
    input logic [7:0] read_data_i,
    input bit       nack_address_i,
    input bit       nack_data_i,
    input bit       stretch_i,
    input integer   stretch_cycles_i
  );
    @(negedge vif.clk);
    while (!vif.cmd_ready)
      @(negedge vif.clk);

    vif.slave_enable          <= 1'b1;
    vif.slave_addr_cfg        <= addr_i;
    vif.slave_read_data_cfg   <= read_data_i;
    vif.slave_nack_address    <= nack_address_i;
    vif.slave_nack_data       <= nack_data_i;
    vif.slave_stretch_enable  <= stretch_i;
    vif.slave_stretch_cycles  <= stretch_cycles_i;

    vif.cmd_read  <= read_i;
    vif.cmd_addr  <= addr_i;
    vif.cmd_wdata <= write_data_i;
    vif.cmd_valid <= 1'b1;

    @(negedge vif.clk);
    vif.cmd_valid <= 1'b0;

    while (!vif.done)
      @(posedge vif.clk);
  endtask

  task automatic check_write(
    input logic [7:0] data_i,
    input bit         nack_address_i,
    input bit         nack_data_i,
    input bit         stretch_i,
    input integer     stretch_cycles_i
  );
    bit expected_error;
    expected_error = nack_address_i || nack_data_i;
    seen_write = 1'b1;
    seen_nack = seen_nack || expected_error;
    seen_stretch = seen_stretch || stretch_i;

    issue_command(1'b0, 7'h50, data_i, 8'h00, nack_address_i,
                  nack_data_i, stretch_i, stretch_cycles_i);
    total_checks++;

    if (vif.ack_error !== expected_error) begin
      errors++;
      $display("WRITE ACK ERROR: expected=%0d actual=%0d",
               expected_error, vif.ack_error);
    end

    if (!expected_error && (vif.slave_write_data !== data_i)) begin
      errors++;
      $display("WRITE DATA ERROR: expected=0x%02h actual=0x%02h",
               data_i, vif.slave_write_data);
    end
  endtask

  task automatic check_read(
    input logic [7:0] data_i,
    input bit         stretch_i,
    input integer     stretch_cycles_i
  );
    seen_read = 1'b1;
    seen_stretch = seen_stretch || stretch_i;

    issue_command(1'b1, 7'h50, 8'h00, data_i, 1'b0, 1'b0,
                  stretch_i, stretch_cycles_i);
    total_checks++;

    if (vif.ack_error !== 1'b0) begin
      errors++;
      $display("READ ACK ERROR: actual=%0d", vif.ack_error);
    end

    if (vif.cmd_rdata !== data_i) begin
      errors++;
      $display("READ DATA ERROR: expected=0x%02h actual=0x%02h",
               data_i, vif.cmd_rdata);
    end
  endtask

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

    check_write(8'hA5, 1'b0, 1'b0, 1'b0, 0);
    check_read (8'h3C,             1'b0, 0);
    check_write(8'h11, 1'b1, 1'b0, 1'b0, 0);
    check_write(8'h22, 1'b0, 1'b1, 1'b0, 0);
    check_write(8'h55, 1'b0, 1'b0, 1'b1, 2);
    check_read (8'hC3,             1'b1, 2);

    $display("========================================");
    $display("I2C EDA PLAYGROUND SMOKE REPORT");
    $display("Checks       : %0d", total_checks);
    $display("Errors       : %0d", errors);
    $display("Write tested : %0d", seen_write);
    $display("Read tested  : %0d", seen_read);
    $display("NACK tested  : %0d", seen_nack);
    $display("Stretch tested: %0d", seen_stretch);
    if ((errors == 0) && seen_write && seen_read && seen_nack && seen_stretch)
      $display("I2C_EDA_SMOKE_PASS");
    else
      $display("I2C_EDA_SMOKE_FAIL");
    $display("========================================");
    $finish;
  end

  initial begin
    $dumpfile("i2c_eda_smoke.vcd");
    $dumpvars(0, i2c_eda_smoke_tb);
  end

endmodule

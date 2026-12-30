interface i2c_if (input logic clk);
  logic       rst_n;

  logic       cmd_valid;
  logic       cmd_read;
  logic [6:0] cmd_addr;
  logic [7:0] cmd_wdata;
  logic [7:0] cmd_rdata;
  logic       cmd_ready;
  logic       busy;
  logic       done;
  logic       ack_error;

  logic       master_scl_oe;
  logic       master_sda_oe;
  logic       slave_scl_oe;
  logic       slave_sda_oe;

  // Two open-drain drivers share each resolved bus line.
  tri1 scl;
  tri1 sda;
  assign scl = master_scl_oe ? 1'b0 : 1'bz;
  assign scl = slave_scl_oe  ? 1'b0 : 1'bz;
  assign sda = master_sda_oe ? 1'b0 : 1'bz;
  assign sda = slave_sda_oe  ? 1'b0 : 1'bz;

  // Configuration and observation signals for the slave BFM.
  logic       slave_enable;
  logic [6:0] slave_addr_cfg;
  logic [7:0] slave_read_data_cfg;
  logic       slave_nack_address;
  logic       slave_nack_data;
  logic       slave_stretch_enable;
  integer     slave_stretch_cycles;
  logic [7:0] slave_write_data;
  logic       slave_write_valid;
  logic       slave_active;

  modport dut (
    input  clk, rst_n, cmd_valid, cmd_read, cmd_addr, cmd_wdata, scl, sda,
    output cmd_rdata, cmd_ready, busy, done, ack_error,
           master_scl_oe, master_sda_oe
  );

  modport tb (
    input  clk, cmd_rdata, cmd_ready, busy, done, ack_error, scl, sda,
          slave_write_data, slave_write_valid, slave_active,
    output rst_n, cmd_valid, cmd_read, cmd_addr, cmd_wdata,
           slave_enable, slave_addr_cfg, slave_read_data_cfg,
           slave_nack_address, slave_nack_data, slave_stretch_enable,
           slave_stretch_cycles
  );

endinterface

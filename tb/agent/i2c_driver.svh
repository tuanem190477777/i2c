`ifndef I2C_DRIVER_SVH
`define I2C_DRIVER_SVH

class i2c_driver extends uvm_driver #(i2c_cmd_item);
  `uvm_component_utils(i2c_driver)

  virtual i2c_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual i2c_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "i2c_driver did not receive a virtual interface")
  endfunction

  task drive_command(i2c_cmd_item tr);
    @(negedge vif.clk);
    wait (vif.rst_n);

    while (!vif.cmd_ready)
      @(negedge vif.clk);

    // Configure the slave before presenting the command to the DUT.
    vif.slave_enable          <= 1'b1;
    vif.slave_addr_cfg        <= tr.addr;
    vif.slave_read_data_cfg   <= tr.slave_read_data;
    vif.slave_nack_address    <= tr.slave_nack_address;
    vif.slave_nack_data       <= tr.slave_nack_data;
    vif.slave_stretch_enable  <= tr.slave_stretch_enable;
    vif.slave_stretch_cycles  <= tr.slave_stretch_cycles;

    vif.cmd_read  <= tr.read;
    vif.cmd_addr  <= tr.addr;
    vif.cmd_wdata <= tr.wdata;
    vif.cmd_valid <= 1'b1;

    @(negedge vif.clk);
    vif.cmd_valid <= 1'b0;

    // The master accepts only one command at a time and pulses done once.
    while (!vif.done)
      @(posedge vif.clk);
  endtask

  task run_phase(uvm_phase phase);
    vif.cmd_valid <= 1'b0;
    forever begin
      seq_item_port.get_next_item(req);
      drive_command(req);
      seq_item_port.item_done();
    end
  endtask
endclass

`endif

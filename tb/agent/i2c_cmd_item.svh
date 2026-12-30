`ifndef I2C_CMD_ITEM_SVH
`define I2C_CMD_ITEM_SVH

class i2c_cmd_item extends uvm_sequence_item;
  rand bit        read;
  rand bit [6:0]  addr;
  rand bit [7:0]  wdata;

  // These fields configure the slave BFM for this transaction.
  rand bit [7:0]  slave_read_data;
  rand bit        slave_nack_address;
  rand bit        slave_nack_data;
  rand bit        slave_stretch_enable;
  rand int unsigned slave_stretch_cycles;

  // Filled by the monitor when the command completes.
  bit [7:0]       rdata;
  bit             ack_error;
  bit             expect_ack_error;
  bit [7:0]       expected_rdata;

  constraint c_stretch_cycles {
    if (!slave_stretch_enable)
      slave_stretch_cycles == 0;
    else
      slave_stretch_cycles inside {[1:3]};
  }

  `uvm_object_utils_begin(i2c_cmd_item)
    `uvm_field_int(read,                 UVM_ALL_ON)
    `uvm_field_int(addr,                 UVM_ALL_ON)
    `uvm_field_int(wdata,                UVM_ALL_ON)
    `uvm_field_int(slave_read_data,      UVM_ALL_ON)
    `uvm_field_int(slave_nack_address,  UVM_ALL_ON)
    `uvm_field_int(slave_nack_data,     UVM_ALL_ON)
    `uvm_field_int(slave_stretch_enable,UVM_ALL_ON)
    `uvm_field_int(slave_stretch_cycles,UVM_ALL_ON)
    `uvm_field_int(rdata,                UVM_ALL_ON)
    `uvm_field_int(ack_error,            UVM_ALL_ON)
    `uvm_field_int(expect_ack_error,     UVM_ALL_ON)
    `uvm_field_int(expected_rdata,      UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "i2c_cmd_item");
    super.new(name);
  endfunction
endclass

`endif

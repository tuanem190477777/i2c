`ifndef I2C_SEQUENCER_SVH
`define I2C_SEQUENCER_SVH

class i2c_sequencer extends uvm_sequencer #(i2c_cmd_item);
  `uvm_component_utils(i2c_sequencer)
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass

`endif

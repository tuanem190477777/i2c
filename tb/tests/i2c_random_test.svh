`ifndef I2C_RANDOM_TEST_SVH
`define I2C_RANDOM_TEST_SVH

class i2c_random_test extends i2c_base_test;
  `uvm_component_utils(i2c_random_test)
  function new(string name, uvm_component parent); super.new(name, parent); endfunction
  task run_phase(uvm_phase phase);
    i2c_random_seq seq = i2c_random_seq::type_id::create("seq");
    run_seq(seq, phase);
  endtask
endclass

`endif

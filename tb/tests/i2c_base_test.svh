`ifndef I2C_BASE_TEST_SVH
`define I2C_BASE_TEST_SVH

class i2c_base_test extends uvm_test;
  `uvm_component_utils(i2c_base_test)

  i2c_env env;
  virtual i2c_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    // End a hung run with a fatal error; +UVM_TIMEOUT can change it.
    uvm_root::get().set_timeout(10ms, 1);
    if (!uvm_config_db#(virtual i2c_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "i2c_base_test did not receive a virtual interface")
    env = i2c_env::type_id::create("env", this);
    uvm_config_db#(virtual i2c_if)::set(this, "env*", "vif", vif);
  endfunction

  task run_seq(uvm_sequence #(i2c_cmd_item) seq, uvm_phase phase);
    phase.raise_objection(this);
    wait (vif.rst_n);
    seq.start(env.agent.sequencer);
    // Let the monitor and scoreboard consume the final completion event.
    repeat (4) @(posedge vif.clk);
    phase.drop_objection(this);
  endtask
endclass

`endif

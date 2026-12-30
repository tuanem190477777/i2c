`ifndef I2C_MONITOR_SVH
`define I2C_MONITOR_SVH

class i2c_monitor extends uvm_monitor;
  `uvm_component_utils(i2c_monitor)

  virtual i2c_if vif;
  uvm_analysis_port #(i2c_cmd_item) ap;
  i2c_cmd_item pending;
  bit          pending_valid;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual i2c_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "i2c_monitor did not receive a virtual interface")
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      @(posedge vif.clk);
      if (!vif.rst_n)
        continue;

      if (vif.cmd_valid && vif.cmd_ready) begin
        pending = i2c_cmd_item::type_id::create("pending");
        pending.read                = vif.cmd_read;
        pending.addr                = vif.cmd_addr;
        pending.wdata               = vif.cmd_wdata;
        pending.slave_read_data     = vif.slave_read_data_cfg;
        pending.slave_nack_address  = vif.slave_nack_address;
        pending.slave_nack_data     = vif.slave_nack_data;
        pending.slave_stretch_enable= vif.slave_stretch_enable;
        pending.slave_stretch_cycles= vif.slave_stretch_cycles;
        pending_valid               = 1'b1;
      end

      if (vif.done && pending_valid) begin
        i2c_cmd_item completed;
        completed = i2c_cmd_item::type_id::create("completed");
        completed.copy(pending);
        completed.rdata          = vif.cmd_rdata;
        completed.ack_error      = vif.ack_error;
        completed.expected_rdata = pending.slave_read_data;
        completed.expect_ack_error = pending.slave_nack_address ||
                                     pending.slave_nack_data;
        ap.write(completed);
        pending_valid = 1'b0;
      end
    end
  endtask
endclass

`endif

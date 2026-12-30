`ifndef I2C_COVERAGE_SVH
`define I2C_COVERAGE_SVH

class i2c_coverage extends uvm_subscriber #(i2c_cmd_item);
  `uvm_component_utils(i2c_coverage)

  covergroup i2c_cg with function sample(
    bit read_i,
    bit ack_error_i,
    bit stretch_i,
    bit [6:0] addr_i
  );
    cp_direction: coverpoint read_i {
      bins write = {1'b0};
      bins read  = {1'b1};
    }
    cp_ack: coverpoint ack_error_i {
      bins ack  = {1'b0};
      bins nack = {1'b1};
    }
    cp_stretch: coverpoint stretch_i {
      bins no_stretch = {1'b0};
      bins stretched  = {1'b1};
    }
    cp_address: coverpoint addr_i {
      bins default_slave = {7'h50};
      bins other_address = {[7'h00:7'h4f], [7'h51:7'h7f]};
    }
    direction_x_ack: cross cp_direction, cp_ack;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    i2c_cg = new();
  endfunction

  function void write(i2c_cmd_item t);
    i2c_cg.sample(t.read, t.ack_error, t.slave_stretch_enable, t.addr);
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("I2C_COV", $sformatf(
      "Functional coverage=%0.2f%%", i2c_cg.get_coverage()), UVM_LOW)
  endfunction
endclass

`endif

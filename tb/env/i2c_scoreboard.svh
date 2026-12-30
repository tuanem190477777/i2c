`ifndef I2C_SCOREBOARD_SVH
`define I2C_SCOREBOARD_SVH

class i2c_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(i2c_scoreboard)

  uvm_analysis_imp #(i2c_cmd_item, i2c_scoreboard) analysis_export;
  virtual i2c_if vif;
  int unsigned checks;
  int unsigned errors;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    analysis_export = new("analysis_export", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual i2c_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "i2c_scoreboard did not receive a virtual interface")
  endfunction

  function void write(i2c_cmd_item tr);
    checks++;

    if (tr.ack_error !== tr.expect_ack_error) begin
      errors++;
      `uvm_error("I2C_SCB", $sformatf(
        "ACK result mismatch: read=%0d addr=0x%02h expected_error=%0d actual=%0d",
        tr.read, tr.addr, tr.expect_ack_error, tr.ack_error))
    end

    if (tr.read && !tr.ack_error && (tr.rdata !== tr.expected_rdata)) begin
      errors++;
      `uvm_error("I2C_SCB", $sformatf(
        "Read data mismatch at address 0x%02h: expected=0x%02h actual=0x%02h",
        tr.addr, tr.expected_rdata, tr.rdata))
    end

    if (!tr.read && !tr.ack_error &&
        (vif.slave_write_data !== tr.wdata)) begin
      errors++;
      `uvm_error("I2C_SCB", $sformatf(
        "Write data mismatch at address 0x%02h: expected=0x%02h actual=0x%02h",
        tr.addr, tr.wdata, vif.slave_write_data))
    end
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("I2C_SCB", $sformatf(
      "Scoreboard checks=%0d errors=%0d", checks, errors), UVM_LOW)
    if (errors != 0)
      `uvm_error("I2C_SCB", "I2C_SCOREBOARD_FAIL")
    else
      `uvm_info("I2C_SCB", "I2C_SCOREBOARD_PASS", UVM_LOW)
  endfunction
endclass

`endif

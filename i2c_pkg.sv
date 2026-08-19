package i2c_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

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

  class i2c_sequencer extends uvm_sequencer #(i2c_cmd_item);
    `uvm_component_utils(i2c_sequencer)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
  endclass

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

  class i2c_agent extends uvm_agent;
    `uvm_component_utils(i2c_agent)

    i2c_sequencer sequencer;
    i2c_driver    driver;
    i2c_monitor   monitor;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      sequencer = i2c_sequencer::type_id::create("sequencer", this);
      driver    = i2c_driver::type_id::create("driver", this);
      monitor   = i2c_monitor::type_id::create("monitor", this);
    endfunction

    function void connect_phase(uvm_phase phase);
      driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction
  endclass

  class i2c_env extends uvm_env;
    `uvm_component_utils(i2c_env)

    i2c_agent      agent;
    i2c_scoreboard scoreboard;
    i2c_coverage   coverage;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      agent      = i2c_agent::type_id::create("agent", this);
      scoreboard = i2c_scoreboard::type_id::create("scoreboard", this);
      coverage   = i2c_coverage::type_id::create("coverage", this);
    endfunction

    function void connect_phase(uvm_phase phase);
      agent.monitor.ap.connect(scoreboard.analysis_export);
      agent.monitor.ap.connect(coverage.analysis_export);
    endfunction
  endclass

  class i2c_smoke_seq extends uvm_sequence #(i2c_cmd_item);
    `uvm_object_utils(i2c_smoke_seq)
    function new(string name = "i2c_smoke_seq"); super.new(name); endfunction

    task send(bit read_i, bit [7:0] write_byte, bit [7:0] read_byte);
      i2c_cmd_item tr;
      tr = i2c_cmd_item::type_id::create("tr");
      start_item(tr);
      tr.read                 = read_i;
      tr.addr                 = 7'h50;
      tr.wdata                = write_byte;
      tr.slave_read_data      = read_byte;
      tr.slave_nack_address   = 1'b0;
      tr.slave_nack_data      = 1'b0;
      tr.slave_stretch_enable = 1'b0;
      tr.slave_stretch_cycles = 0;
      finish_item(tr);
    endtask

    task body();
      send(1'b0, 8'hA5, 8'h00);
      send(1'b1, 8'h00, 8'h3C);
    endtask
  endclass

  class i2c_nack_seq extends uvm_sequence #(i2c_cmd_item);
    `uvm_object_utils(i2c_nack_seq)
    function new(string name = "i2c_nack_seq"); super.new(name); endfunction

    task send_nack(bit address_nack, bit data_nack, bit [7:0] write_byte);
      i2c_cmd_item tr;
      tr = i2c_cmd_item::type_id::create("tr");
      start_item(tr);
      tr.read                 = 1'b0;
      tr.addr                 = 7'h50;
      tr.wdata                = write_byte;
      tr.slave_read_data      = 8'h00;
      tr.slave_nack_address   = address_nack;
      tr.slave_nack_data      = data_nack;
      tr.slave_stretch_enable = 1'b0;
      tr.slave_stretch_cycles = 0;
      finish_item(tr);
    endtask

    task body();
      send_nack(1'b1, 1'b0, 8'h11);
      send_nack(1'b0, 1'b1, 8'h22);
    endtask
  endclass

  class i2c_stretch_seq extends uvm_sequence #(i2c_cmd_item);
    `uvm_object_utils(i2c_stretch_seq)
    function new(string name = "i2c_stretch_seq"); super.new(name); endfunction

    task send(bit read_i, bit [7:0] write_byte, bit [7:0] read_byte);
      i2c_cmd_item tr;
      tr = i2c_cmd_item::type_id::create("tr");
      start_item(tr);
      tr.read                 = read_i;
      tr.addr                 = 7'h50;
      tr.wdata                = write_byte;
      tr.slave_read_data      = read_byte;
      tr.slave_nack_address   = 1'b0;
      tr.slave_nack_data      = 1'b0;
      tr.slave_stretch_enable = 1'b1;
      tr.slave_stretch_cycles = 2;
      finish_item(tr);
    endtask

    task body();
      send(1'b0, 8'h55, 8'h00);
      send(1'b1, 8'h00, 8'hC3);
    endtask
  endclass

  class i2c_random_seq extends uvm_sequence #(i2c_cmd_item);
    `uvm_object_utils(i2c_random_seq)
    function new(string name = "i2c_random_seq"); super.new(name); endfunction

    task body();
      i2c_cmd_item tr;
      for (int unsigned n = 0; n < 30; n++) begin
        tr = i2c_cmd_item::type_id::create($sformatf("tr_%0d", n));
        start_item(tr);
        tr.read                 = $urandom_range(1, 0);
        tr.addr                 = (n % 4 == 0) ? 7'h50 : (7'h51 + (n % 3));
        tr.wdata                = $urandom;
        tr.slave_read_data      = $urandom;
        tr.slave_nack_address   = ((n % 13) == 0);
        tr.slave_nack_data      = (!tr.read && ((n % 17) == 0));
        tr.slave_stretch_enable = ((n % 5) == 0);
        tr.slave_stretch_cycles = tr.slave_stretch_enable ? 1 + (n % 3) : 0;
        finish_item(tr);
      end
    endtask
  endclass

  class i2c_base_test extends uvm_test;
    `uvm_component_utils(i2c_base_test)

    i2c_env env;
    virtual i2c_if vif;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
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

  class i2c_smoke_test extends i2c_base_test;
    `uvm_component_utils(i2c_smoke_test)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    task run_phase(uvm_phase phase);
      i2c_smoke_seq seq = i2c_smoke_seq::type_id::create("seq");
      run_seq(seq, phase);
    endtask
  endclass

  class i2c_nack_test extends i2c_base_test;
    `uvm_component_utils(i2c_nack_test)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    task run_phase(uvm_phase phase);
      i2c_nack_seq seq = i2c_nack_seq::type_id::create("seq");
      run_seq(seq, phase);
    endtask
  endclass

  class i2c_stretch_test extends i2c_base_test;
    `uvm_component_utils(i2c_stretch_test)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    task run_phase(uvm_phase phase);
      i2c_stretch_seq seq = i2c_stretch_seq::type_id::create("seq");
      run_seq(seq, phase);
    endtask
  endclass

  class i2c_random_test extends i2c_base_test;
    `uvm_component_utils(i2c_random_test)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    task run_phase(uvm_phase phase);
      i2c_random_seq seq = i2c_random_seq::type_id::create("seq");
      run_seq(seq, phase);
    endtask
  endclass

endpackage

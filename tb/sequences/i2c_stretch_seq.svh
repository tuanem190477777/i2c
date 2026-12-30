`ifndef I2C_STRETCH_SEQ_SVH
`define I2C_STRETCH_SEQ_SVH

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

`endif

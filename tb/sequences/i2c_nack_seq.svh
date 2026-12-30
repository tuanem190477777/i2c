`ifndef I2C_NACK_SEQ_SVH
`define I2C_NACK_SEQ_SVH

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

`endif

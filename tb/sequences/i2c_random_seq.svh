`ifndef I2C_RANDOM_SEQ_SVH
`define I2C_RANDOM_SEQ_SVH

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

`endif

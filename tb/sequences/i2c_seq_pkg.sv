package i2c_seq_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import i2c_agent_pkg::*;

  `include "i2c_smoke_seq.svh"
  `include "i2c_nack_seq.svh"
  `include "i2c_stretch_seq.svh"
  `include "i2c_random_seq.svh"

endpackage

package i2c_test_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import i2c_agent_pkg::*;
  import i2c_env_pkg::*;
  import i2c_seq_pkg::*;

  `include "i2c_base_test.svh"
  `include "i2c_smoke_test.svh"
  `include "i2c_nack_test.svh"
  `include "i2c_stretch_test.svh"
  `include "i2c_random_test.svh"

endpackage

module i2c_slave_bfm #(
  parameter logic [6:0] DEFAULT_ADDR = 7'h50
) (
  input  logic       clk,
  input  logic       rst_n,
  input  logic       enable,
  input  logic [6:0] slave_addr_cfg,
  input  logic [7:0] slave_read_data_cfg,
  input  logic       slave_nack_address,
  input  logic       slave_nack_data,
  input  logic       slave_stretch_enable,
  input  integer     slave_stretch_cycles,
  inout  tri1       scl,
  inout  tri1       sda,
  output logic       scl_oe,
  output logic       sda_oe,
  output logic [7:0] slave_write_data,
  output logic       slave_write_valid,
  output logic       slave_active
);

  logic transaction_active;
  logic [6:0] selected_address;
  logic [7:0] selected_read_data;

  assign slave_active = transaction_active;

  initial begin
    scl_oe           = 1'b0;
    sda_oe           = 1'b0;
    slave_write_data = 8'h00;
    slave_write_valid = 1'b0;
    transaction_active = 1'b0;
  end

  always @(negedge rst_n) begin
    scl_oe             = 1'b0;
    sda_oe             = 1'b0;
    slave_write_valid  = 1'b0;
    transaction_active = 1'b0;
  end

  // A slave may keep SCL low after the master releases it. The master must
  // wait for the resolved line to return high before sampling SDA.
  task automatic maybe_stretch;
    if (slave_stretch_enable && (slave_stretch_cycles > 0)) begin
      scl_oe = 1'b1;
      repeat (slave_stretch_cycles) @(posedge clk);
      scl_oe = 1'b0;
    end
  endtask

  // Drive ACK low or NACK high for the ninth clock, then release SDA.
  task automatic respond_ack(input bit nack);
    sda_oe = nack ? 1'b0 : 1'b1;
    maybe_stretch();
    @(posedge scl);
    @(negedge scl);
    sda_oe = 1'b0;
  endtask

  task automatic handle_transaction;
    logic [7:0] address_byte;
    logic [7:0] received_byte;
    logic [6:0] address_to_match;
    logic       address_nack;
    logic       data_nack;
    logic       is_read;
    int         i;

    address_to_match = (slave_addr_cfg === 7'bx)
                       ? DEFAULT_ADDR : slave_addr_cfg;
    selected_address  = address_to_match;
    selected_read_data = slave_read_data_cfg;

    // Address and R/W byte.
    for (i = 7; i >= 0; i--) begin
      @(posedge scl);
      address_byte[i] = sda;
    end

    is_read     = address_byte[0];
    address_nack = (address_byte[7:1] != address_to_match) ||
                   slave_nack_address;

    @(negedge scl);
    respond_ack(address_nack);

    if (address_nack)
      return;

    if (!is_read) begin
      // One-byte write payload.
      for (i = 7; i >= 0; i--) begin
        @(posedge scl);
        received_byte[i] = sda;
      end

      @(negedge scl);
      slave_write_data  = received_byte;
      slave_write_valid = 1'b1;
      data_nack = slave_nack_data;
      respond_ack(data_nack);
      @(posedge clk);
      slave_write_valid = 1'b0;
    end else begin
      // One-byte read payload. SDA is prepared while SCL is low.
      for (i = 7; i >= 0; i--) begin
        sda_oe = (selected_read_data[i] == 1'b0);
        maybe_stretch();
        @(posedge scl);
        if (i > 0)
          @(negedge scl);
      end

      // The master sends NACK after the final read byte.
      @(negedge scl);
      sda_oe = 1'b0;
      maybe_stretch();
      @(posedge scl);
      @(negedge scl);
      sda_oe = 1'b0;
    end
  endtask

  // SDA falling while SCL is high is the I2C START condition. Data changes
  // occur while SCL is low and therefore do not launch a new transaction.
  always @(negedge sda) begin
    if (enable && rst_n && (scl === 1'b1) && !transaction_active) begin
      transaction_active = 1'b1;
      fork
        begin
          handle_transaction();
          transaction_active = 1'b0;
        end
      join_none
    end
  end

endmodule

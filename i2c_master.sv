module i2c_master #(
  parameter int unsigned CLK_DIV = 4
) (
  input  logic       clk,
  input  logic       rst_n,

  input  logic       cmd_valid,
  input  logic       cmd_read,
  input  logic [6:0] cmd_addr,
  input  logic [7:0] cmd_wdata,
  output logic [7:0] cmd_rdata,
  output logic       cmd_ready,
  output logic       busy,
  output logic       done,
  output logic       ack_error,

  input  logic       scl_i,
  input  logic       sda_i,
  output logic       scl_oe,
  output logic       sda_oe
);

  localparam int unsigned DIV_WIDTH = (CLK_DIV <= 1) ? 1 : $clog2(CLK_DIV);

  typedef enum logic [4:0] {
    ST_IDLE,
    ST_START_A,
    ST_START_B,
    ST_TX_SETUP,
    ST_TX_RAISE,
    ST_TX_HIGH,
    ST_TX_FALL,
    ST_ACK_RAISE,
    ST_ACK_HIGH,
    ST_ACK_FALL,
    ST_RX_SETUP,
    ST_RX_RAISE,
    ST_RX_HIGH,
    ST_RX_FALL,
    ST_NACK_RAISE,
    ST_NACK_HIGH,
    ST_NACK_FALL,
    ST_STOP_A,
    ST_STOP_RAISE,
    ST_STOP_HIGH,
    ST_STOP_RELEASE
  } state_t;

  typedef enum logic {
    PHASE_ADDRESS,
    PHASE_DATA
  } tx_phase_t;

  state_t                  state;
  tx_phase_t               tx_phase;
  logic [DIV_WIDTH-1:0]    div_cnt;
  logic [7:0]              tx_shift;
  logic [7:0]              rx_shift;
  logic [6:0]              addr_latched;
  logic [7:0]              wdata_latched;
  logic                    read_latched;
  logic [3:0]              bit_index;
  logic                    ack_received;

  assign cmd_ready = !busy;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state         <= ST_IDLE;
      tx_phase      <= PHASE_ADDRESS;
      div_cnt       <= '0;
      tx_shift      <= '0;
      rx_shift      <= '0;
      addr_latched  <= '0;
      wdata_latched <= '0;
      read_latched  <= 1'b0;
      bit_index     <= '0;
      ack_received  <= 1'b0;
      cmd_rdata     <= '0;
      busy          <= 1'b0;
      done          <= 1'b0;
      ack_error     <= 1'b0;
      scl_oe        <= 1'b0;
      sda_oe        <= 1'b0;
    end else begin
      done <= 1'b0;

      if (!busy) begin
        div_cnt <= '0;
        if (cmd_valid) begin
          addr_latched  <= cmd_addr;
          wdata_latched <= cmd_wdata;
          read_latched  <= cmd_read;
          ack_error     <= 1'b0;
          busy          <= 1'b1;
          state         <= ST_START_A;
        end
      end else if (div_cnt == CLK_DIV - 1) begin
        div_cnt <= '0;

        case (state)
          ST_START_A: begin
            // SDA falls while SCL is released high: START.
            sda_oe <= 1'b1;
            state  <= ST_START_B;
          end

          ST_START_B: begin
            // Pull SCL low before transmitting the first bit.
            scl_oe   <= 1'b1;
            tx_shift <= {addr_latched, read_latched};
            tx_phase <= PHASE_ADDRESS;
            bit_index <= 4'd7;
            state    <= ST_TX_SETUP;
          end

          ST_TX_SETUP: begin
            scl_oe <= 1'b1;
            // Open-drain convention: drive low for a zero, release for one.
            sda_oe <= ~tx_shift[bit_index];
            state  <= ST_TX_RAISE;
          end

          ST_TX_RAISE: begin
            scl_oe <= 1'b0;
            state  <= ST_TX_HIGH;
          end

          ST_TX_HIGH: begin
            // A slave may hold SCL low during the high phase.
            if (scl_i)
              state <= ST_TX_FALL;
          end

          ST_TX_FALL: begin
            scl_oe <= 1'b1;
            if (bit_index == 0) begin
              sda_oe <= 1'b0;
              state  <= ST_ACK_RAISE;
            end else begin
              bit_index <= bit_index - 1'b1;
              state     <= ST_TX_SETUP;
            end
          end

          ST_ACK_RAISE: begin
            sda_oe <= 1'b0;
            scl_oe <= 1'b0;
            state  <= ST_ACK_HIGH;
          end

          ST_ACK_HIGH: begin
            if (scl_i) begin
              ack_received <= ~sda_i;
              state         <= ST_ACK_FALL;
            end
          end

          ST_ACK_FALL: begin
            scl_oe <= 1'b1;
            if (!ack_received) begin
              ack_error <= 1'b1;
              state     <= ST_STOP_A;
            end else if (tx_phase == PHASE_ADDRESS) begin
              if (read_latched) begin
                bit_index <= 4'd7;
                state     <= ST_RX_SETUP;
              end else begin
                tx_shift  <= wdata_latched;
                tx_phase  <= PHASE_DATA;
                bit_index <= 4'd7;
                state     <= ST_TX_SETUP;
              end
            end else begin
              state <= ST_STOP_A;
            end
          end

          ST_RX_SETUP: begin
            scl_oe <= 1'b1;
            sda_oe <= 1'b0;
            state  <= ST_RX_RAISE;
          end

          ST_RX_RAISE: begin
            scl_oe <= 1'b0;
            state  <= ST_RX_HIGH;
          end

          ST_RX_HIGH: begin
            if (scl_i) begin
              rx_shift[bit_index] <= sda_i;
              state               <= ST_RX_FALL;
            end
          end

          ST_RX_FALL: begin
            scl_oe <= 1'b1;
            if (bit_index == 0) begin
              cmd_rdata <= rx_shift;
              // One-byte read: release SDA for the master's NACK.
              sda_oe <= 1'b0;
              state  <= ST_NACK_RAISE;
            end else begin
              bit_index <= bit_index - 1'b1;
              state     <= ST_RX_SETUP;
            end
          end

          ST_NACK_RAISE: begin
            sda_oe <= 1'b0;
            scl_oe <= 1'b0;
            state  <= ST_NACK_HIGH;
          end

          ST_NACK_HIGH: begin
            if (scl_i)
              state <= ST_NACK_FALL;
          end

          ST_NACK_FALL: begin
            scl_oe <= 1'b1;
            state  <= ST_STOP_A;
          end

          ST_STOP_A: begin
            // Ensure both lines are low before releasing SCL then SDA.
            scl_oe <= 1'b1;
            sda_oe <= 1'b1;
            state  <= ST_STOP_RAISE;
          end

          ST_STOP_RAISE: begin
            scl_oe <= 1'b0;
            state  <= ST_STOP_HIGH;
          end

          ST_STOP_HIGH: begin
            if (scl_i)
              state <= ST_STOP_RELEASE;
          end

          ST_STOP_RELEASE: begin
            // SDA rises while SCL is high: STOP.
            sda_oe <= 1'b0;
            busy   <= 1'b0;
            done   <= 1'b1;
            state  <= ST_IDLE;
          end

          default: begin
            state <= ST_IDLE;
            busy  <= 1'b0;
            scl_oe <= 1'b0;
            sda_oe <= 1'b0;
          end
        endcase
      end else begin
        div_cnt <= div_cnt + 1'b1;
      end
    end
  end

endmodule

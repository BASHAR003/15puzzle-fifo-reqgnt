module fifo #(
  parameter int unsigned DEPTH = 64,  // number of entries
  parameter int unsigned WIDTH = 64   // data width
) (
  input  logic                 clk,
  input  logic                 rst,

  // Enqueue side (producer -> FIFO)
  input  logic                 enq_valid,
  output logic                 enq_ready,
  input  logic [WIDTH-1:0]     enq_data,

  // Dequeue side (FIFO -> consumer)
  output logic                 deq_valid,
  input  logic                 deq_ready,
  output logic [WIDTH-1:0]     deq_data,

  // Status
  output logic                 full,
  output logic                 empty
);

  // ------------------------------
  // Storage and pointers
  // ------------------------------
  localparam int unsigned PTRW = (DEPTH <= 1) ? 1 : $clog2(DEPTH);

  logic [WIDTH-1:0] mem [0:DEPTH-1];
  logic [PTRW-1:0]  wr_ptr, rd_ptr;
  logic [PTRW:0]    count;               // range 0..DEPTH

  // Handshake qualifies
  logic do_enq, do_deq;

  // ------------------------------
  // Flags & handshake
  // ------------------------------
  assign empty     = (count == 0);
  assign full      = (count == DEPTH);
  assign enq_ready = !full;
  assign deq_valid = !empty;

  assign do_enq = enq_valid && enq_ready;
  assign do_deq = deq_valid && deq_ready;

  // ------------------------------
  // Sequential logic
  // ------------------------------
  always_ff @(posedge clk or negedge rst) begin
    if (!rst) begin
      wr_ptr   <= '0;
      rd_ptr   <= '0;
      count    <= '0;
      deq_data <= '0;
    end else begin
      // write on enqueue
      if (do_enq) begin
        mem[wr_ptr] <= enq_data;
        wr_ptr      <= (wr_ptr == DEPTH-1) ? '0 : wr_ptr + 1'b1;
      end

      // read on dequeue (registered output)
      if (do_deq) begin
        deq_data <= mem[rd_ptr];
        rd_ptr   <= (rd_ptr == DEPTH-1) ? '0 : rd_ptr + 1'b1;
      end

      // count update
      unique case ({do_enq, do_deq})
        2'b10: count <= count + 1'b1;   // enqueue only
        2'b01: count <= count - 1'b1;   // dequeue only
        default: /* no change */ ;
      endcase
    end
  end

// Instructions:
// 1. Implement "property P;" below.
// 2. Use auxiliary code.
// 3. Do not change the name of the property (keep it "P").
// 4. Do not change the label of the assert (keep it "A").

// ============================================================================
// AUXILIARY CODE 
// ============================================================================


// This wire is intentionally undriven. The formal tool will explore all
// possible assignments to find any violation. This means that the formal
// tool will pick an item to track randomly, but also in this way it can explore all 
// possible transactions in "parallel".
wire select_tr;

logic tracking;                  // 1 = currently tracking a transaction
logic [WIDTH-1:0] cap_data;      // Captured data from the selected transaction
logic [PTRW-1:0] cap_ptr;        // Captured write pointer (position in FIFO)


// States:
//   tracking=0: IDLE - waiting for formal tool to select a transaction
//   tracking=1: ACTIVE - waiting for rd_ptr to reach our captured position
always_ff @(posedge clk or negedge rst) begin
    if (!rst) begin
        tracking <= 1'b0;
        cap_data <= '0;
        cap_ptr  <= '0;
    end else begin
        if (!tracking) begin
            // IDLE: Wait for selection during enqueue
            if (select_tr && do_enq) begin
                tracking <= 1'b1;
                cap_data <= enq_data;
                cap_ptr  <= wr_ptr;    // Remember where we wrote
            end
        end else begin
            // ACTIVE: Wait for our item to be read
            if (rd_ptr == cap_ptr && do_deq) begin
                tracking <= 1'b0;      // Our item is being dequeued
            end
        end
    end
end
// ============================================================================
// PROPERTY P 
// ============================================================================
// When rd_ptr matches our captured position and a dequeue occurs,
// the output data (next cycle due to registered output) must match.

property P;
    @(posedge clk) disable iff (!rst)
    (tracking && rd_ptr == cap_ptr && do_deq)
    |=> (deq_data == cap_data);
endproperty

A: assert property (P);

endmodule

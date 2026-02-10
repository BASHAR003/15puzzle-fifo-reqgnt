module reqgnt(
    input logic clk,
    input logic rst,
    input logic req,
    input logic gnt
);

localparam int MIN_DELAY = 2;
localparam int MAX_DELAY = 8;

// ============================================================================
// AUXILIARY CODE
// ============================================================================

logic [MAX_DELAY-1:0] pending_req;

localparam int WINDOW_SIZE = MAX_DELAY - MIN_DELAY + 1;
localparam int CREDIT_BITS = $clog2(WINDOW_SIZE + 2);

// Track how many requests are in the window (entered but not exited)
logic [CREDIT_BITS-1:0] reqs_in_window;

// Track how many grants have been given to requests in the window
logic [CREDIT_BITS-1:0] gnts_in_window;

logic credit_in;
logic credit_out;

always_ff @(posedge clk) begin
    if (rst) begin
        pending_req <= '0;
    end else begin
        pending_req <= {pending_req[MAX_DELAY-2:0], req};
    end
end

assign credit_in  = pending_req[MIN_DELAY - 1];
assign credit_out = pending_req[MAX_DELAY - 1];

// Count requests currently in window
always_ff @(posedge clk) begin
    if (rst) begin
        reqs_in_window <= '0;
    end else begin
        reqs_in_window <= reqs_in_window + credit_in - credit_out;
    end
end

// Count grants given - guard against underflow
always_ff @(posedge clk) begin
    if (rst) begin
        gnts_in_window <= '0;
    end else begin
        // Only decrement if we have grants to consume
        // This prevents underflow, but property will catch the violation
        if (credit_out && gnts_in_window == 0 && !gnt) begin
            // Would underflow - keep at 0 (property will fail anyway)
            gnts_in_window <= '0;
        end else begin
            gnts_in_window <= gnts_in_window + gnt - credit_out;
        end
    end
end

// ============================================================================
// PROPERTY P
// ============================================================================

property P;
    @(posedge clk) disable iff (rst)
    (
        // Backward: can't grant more than pending requests
        (gnt |-> (gnts_in_window < reqs_in_window || credit_in))
        and
        // Forward: exiting request must have been granted
        (credit_out |-> (gnts_in_window > 0 || gnt))
    );
endproperty

A: assert property (P);

endmodule

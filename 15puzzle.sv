module puzzle (clk, rst, cells, direction,
               iv_0_1, iv_0_2, iv_0_3,
               iv_1_0, iv_1_1, iv_1_2, iv_1_3,
               iv_2_0, iv_2_1, iv_2_2, iv_2_3,
               iv_3_0, iv_3_1, iv_3_2, iv_3_3);

input           clk, rst;
input reg[1:0]  direction;
output reg[3:0] cells[3:0][3:0];
reg[1:0]        empty_x; // x-position of the empty cell
reg[1:0]        empty_y; // y-position of the empty cell

// ============================================================================
// SYMBOLIC INPUTS - Initial tile values (15 tiles, cell[0][0] is always 0)
// ============================================================================
input [3:0] iv_0_1, iv_0_2, iv_0_3;
input [3:0] iv_1_0, iv_1_1, iv_1_2, iv_1_3;
input [3:0] iv_2_0, iv_2_1, iv_2_2, iv_2_3;
input [3:0] iv_3_0, iv_3_1, iv_3_2, iv_3_3;

// ============================================================================
// VALIDITY CONSTRAINT - Ensure unique permutation of 1-15
// ============================================================================
// Use a 16-bit vector where bit i indicates if value i is present
// For a valid board: bit 0 is set (fixed at cell[0][0]), bits 1-15 must each be set exactly once

wire [15:0] seen;

// Check which values are present among the 15 symbolic inputs
// Each input sets its corresponding bit in the seen vector
genvar v;
generate
    for (v = 0; v < 16; v = v + 1) begin : check_value
        assign seen[v] = (v == 0) ? 1'b1 :  // Value 0 is fixed at cell[0][0]
                         ((iv_0_1 == v) || (iv_0_2 == v) || (iv_0_3 == v) ||
                          (iv_1_0 == v) || (iv_1_1 == v) || (iv_1_2 == v) || (iv_1_3 == v) ||
                          (iv_2_0 == v) || (iv_2_1 == v) || (iv_2_2 == v) || (iv_2_3 == v) ||
                          (iv_3_0 == v) || (iv_3_1 == v) || (iv_3_2 == v) || (iv_3_3 == v));
    end
endgenerate

// Valid permutation: all 16 values (0-15) must be present exactly once
// Since we check presence and have exactly 16 cells, all bits being 1 ensures uniqueness
wire valid_permutation;
assign valid_permutation = &seen;  // All bits must be 1

// Assume property to constrain the tool to only valid initial states
assume_valid: assume property (@(posedge clk) valid_permutation);

// ============================================================================
// MAIN STATE MACHINE - Puzzle Logic
// ============================================================================
always @ (posedge clk) begin
  if (~rst) begin
    // --------------------------------------------------------
    // Initial State: Empty at (0,0), other cells from symbolic inputs
    // --------------------------------------------------------
    cells[0][0] <= 4'd0;     // Empty cell fixed at top-left
    //cells[0][1] <= iv_0_1;   // Symbolic initial values
    cells[0][2] <= iv_0_2;
    cells[0][3] <= iv_0_3;
    cells[1][0] <= iv_1_0;
    cells[1][1] <= iv_1_1;
    cells[1][2] <= iv_1_2;
    cells[1][3] <= iv_1_3;
    cells[2][0] <= iv_2_0;
    cells[2][1] <= iv_2_1;
    cells[2][2] <= iv_2_2;
    cells[2][3] <= iv_2_3;
    cells[3][0] <= iv_3_0;
    cells[3][1] <= iv_3_1;
    cells[3][2] <= iv_3_2;
    cells[3][3] <= iv_3_3;
    
    // Empty cell position
    empty_x <= 2'd0;
    empty_y <= 2'd0;
    
  end else begin
    // --------------------------------------------------------
    // MOVEMENT LOGIC
    // --------------------------------------------------------
    if (direction == 2'b00 && empty_y > 2'd0) begin // left
        cells[empty_x][empty_y] <= cells[empty_x][empty_y-1];
        cells[empty_x][empty_y-1] <= 0;
        empty_y <= empty_y - 1;
    end
    if (direction == 2'b01 && empty_y < 2'd3) begin // right
        cells[empty_x][empty_y] <= cells[empty_x][empty_y+1];
        cells[empty_x][empty_y+1] <= 0;
        empty_y <= empty_y + 1;
    end
    if (direction == 2'b10 && empty_x > 2'd0) begin // up
        cells[empty_x][empty_y] <= cells[empty_x-1][empty_y];
        cells[empty_x-1][empty_y] <= 0;
        empty_x <= empty_x - 1;
    end
    if (direction == 2'b11 && empty_x < 2'd3) begin // down
        cells[empty_x][empty_y] <= cells[empty_x+1][empty_y];
        cells[empty_x+1][empty_y] <= 0;
        empty_x <= empty_x + 1;
    end
  end
end

// ============================================================================
// AUXILIARY CODE 
// ============================================================================
// Track which cells the empty cell has visited during the trace.
// Bit index = empty_x * 4 + empty_y 

reg [15:0] visited;

// Check if all cells have been visited (all 16 bits are 1)
wire all_visited;
assign all_visited = &visited;  // Reduction AND, true when all bits are 1


wire [3:0] current_idx;
assign current_idx = {empty_x, empty_y};  

// Calculate next position index based on direction
wire [3:0] next_idx_left, next_idx_right, next_idx_up, next_idx_down;
assign next_idx_left  = {empty_x, empty_y - 2'd1};
assign next_idx_right = {empty_x, empty_y + 2'd1};
assign next_idx_up    = {empty_x - 2'd1, empty_y};
assign next_idx_down  = {empty_x + 2'd1, empty_y};

always @(posedge clk) begin
    if (~rst) begin
        // Initialize: only starting position (0,0) is visited
        visited <= 16'b0000_0000_0000_0001;  // bit[0] = 1
    end else begin
        // Mark new position as visited based on valid move
        if (direction == 2'b00 && empty_y > 2'd0) begin      // left
            visited[next_idx_left] <= 1'b1;
        end
        if (direction == 2'b01 && empty_y < 2'd3) begin      // right
            visited[next_idx_right] <= 1'b1;
        end
        if (direction == 2'b10 && empty_x > 2'd0) begin      // up
            visited[next_idx_up] <= 1'b1;
        end
        if (direction == 2'b11 && empty_x < 2'd3) begin      // down
            visited[next_idx_down] <= 1'b1;
        end
    end
end

// ============================================================================
// SOLUTION DEFINITION
// ============================================================================
// The standard 15-puzzle solution: ordered 1-15, empty cell at bottom-right (3,3)
wire solution = cells[0][0] == 1 &
                cells[0][1] == 2 &
                cells[0][2] == 3 &
                cells[0][3] == 4 &
                cells[1][0] == 5 &
                cells[1][1] == 6 &
                cells[1][2] == 7 &
                cells[1][3] == 8 &
                cells[2][0] == 9 &
                cells[2][1] == 10 &
                cells[2][2] == 11 &
                cells[2][3] == 12 &
                cells[3][0] == 13 &
                cells[3][1] == 14 &
                cells[3][2] == 15 &
                cells[3][3] == 0;

// Original cover property kept for reference to check solution where all cells visited is not required
c: cover property (@(posedge clk) solution);

// Instructions:
// 1. Implement "property P;" below.
// 2. Use auxiliary code if needed.
// 3. Do not change the name of the property (keep it "P").
// 4. Do not change the label of the assert (keep it "A".
// 5. You are allowed to make changes to the module above so long as these
//    changes do not alter the transition rules of the puzzle.

// ============================================================================
// PROPERTY P 
// ============================================================================
// The cover property triggers when:
// 1. The puzzle is solved (solution == 1)
// 2. The empty cell has visited all 16 positions (all_visited == 1)

property P;
    @(posedge clk) (solution && all_visited);
endproperty

A: cover property (P);

endmodule

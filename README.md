# Formal Verification — Homework 3

**Author:** Bashar Sulieman  
**Course:** Formal Verification, Winter 2026, Technion  
**Tool:** Cadence JasperGold (Formal Verification)

---

## Problem 1: Request–Grant Protocol (`reqgnt.sv`)

### Problem Description

Verify that a request–grant handshake protocol satisfies two properties within a **[2, 8] cycle delay window**:

1. **Forward (liveness):** Every `req` must receive a corresponding `gnt` within 2–8 clock cycles.
2. **Backward (safety):** Every `gnt` must correspond to a pending `req` — no spurious grants are allowed.

### Approach

We use a **credit-counting** mechanism rather than per-bit tracking:

- **Shift register** (`pending_req`): An 8-bit shift register captures the history of `req`. A request enters the eligible grant window when it reaches position `MIN_DELAY - 1` (`credit_in`) and exits the window at position `MAX_DELAY - 1` (`credit_out`).
- **`reqs_in_window` counter:** Tracks how many requests are currently inside the [2, 8] delay window (incremented by `credit_in`, decremented by `credit_out`).
- **`gnts_in_window` counter:** Tracks how many grants have been issued against requests in the window (incremented by `gnt`, decremented by `credit_out`).

### Property P

The property is a conjunction of two sub-properties:

- **Backward check:** `gnt |-> (gnts_in_window < reqs_in_window || credit_in)` — a grant is only valid if there are ungranted requests in the window.
- **Forward check:** `credit_out |-> (gnts_in_window > 0 || gnt)` — when a request exits the window, it must have been granted (either previously or right now).

---

## Problem 2: FIFO Verification (`fifo.sv`)

### Problem Description

Verify that a parameterized FIFO (depth 64, width 64) correctly preserves data integrity — i.e., every item dequeued matches the item that was enqueued at the same FIFO position (FIFO ordering is maintained).

### Approach

We use a **transaction-tracking** technique with a nondeterministic selection wire:

- **`select_tr` wire:** An intentionally undriven wire. The formal verification tool explores all possible assignments, effectively selecting an arbitrary enqueue transaction to track.
- **`tracking` flag:** Goes high when `select_tr` coincides with a valid enqueue (`do_enq`). At that point, we capture:
  - `cap_data`: the data being enqueued.
  - `cap_ptr`: the write pointer at the time of enqueue (i.e., the FIFO slot where data is stored).
- **Completion:** When `rd_ptr` reaches `cap_ptr` and a dequeue occurs (`do_deq`), the tracked transaction is complete and `tracking` returns to 0.

### Property P

```
(tracking && rd_ptr == cap_ptr && do_deq) |=> (deq_data == cap_data)
```

When the read pointer reaches the captured write position and a dequeue happens, the dequeued data (available next cycle due to registered output) must match the originally enqueued data. Since the formal tool explores all possible `select_tr` assignments, this effectively verifies data integrity for every possible transaction.

---

## Problem 3: 15-Puzzle (`15puzzle.sv`)

### Problem Description

Find the minimum-length sequence of moves that solves the 15-puzzle (4×4 sliding tile grid) under two constraints:

1. **Correct solution:** Tiles must be arranged in ascending order (1–15), with the empty cell (0) at position (3, 3).
2. **Full coverage:** The empty cell must pass through **all 16 cells** of the grid during the solution path.

The initial configuration has the empty cell at position (0, 0), and the remaining 15 tiles hold distinct values 1–15 (the specific arrangement is chosen symbolically by the formal tool).

### Approach

- **Symbolic initial state:** The 15 tile values are declared as unconstrained inputs (`iv_0_1`, ..., `iv_3_3`). A `generate` block constructs a `seen` bitvector to verify that all values 0–15 appear exactly once, enforced via an `assume` property (`valid_permutation`).
- **Movement logic:** The `direction` input (2-bit, chosen by the formal tool) controls four moves: left, right, up, down. Boundary checks prevent invalid moves.
- **Visited tracking:** A 16-bit `visited` register tracks which cells the empty cell has occupied. Each bit corresponds to a cell index (`empty_x * 4 + empty_y`). On each valid move, the destination cell's bit is set.
- **Solution check:** A combinational wire `solution` checks whether all 16 cells hold their target values.

### Property P

```
@(posedge clk) (solution && all_visited)
```

This is a **cover property** — the formal tool searches for a trace (sequence of moves) that reaches a state where the puzzle is solved AND the empty cell has visited every cell. The shortest such trace gives the minimum number of moves. An additional cover property `c` without the `all_visited` constraint is kept for reference.

---

## File Structure

| File | Problem | Type |
|------|---------|------|
| `reqgnt.sv` | Request–Grant Protocol | Assert property (safety + liveness) |
| `fifo.sv` | FIFO Data Integrity | Assert property (data preservation) |
| `15puzzle.sv` | 15-Puzzle Minimum Path | Cover property (reachability) |

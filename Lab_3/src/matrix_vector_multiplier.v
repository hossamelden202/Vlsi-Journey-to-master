// STUDENT TO COMPLETE THIS MODULE
//
// This file is a template for your power-optimized accelerator.
//
// GOAL:
// Re-implement the matrix-vector multiplier to achieve the *lowest possible power consumption*.
// Your focus should be on reducing *dynamic power* (switching power).
//
// CONCEPTS TO CONSIDER:
// Think about when computation is truly necessary. Can you prevent unnecessary
// switching activity in the datapath or stop the clock to idle components? 
// Techniques like **Operand Isolation** and **Clock Gating** are commonly used.
//
// BASELINE BEHAVIOR:
// The code below implements the baseline functionality correctly, but without
// any specific power optimizations. Use it as your starting point.
//


module matrix_vector_multiplier #(
    parameter N     = 3, // Matrix/Vector dimension
    parameter WIDTH = 8  // Bit-width for each element
)(
    input  wire                   clk,
    input  wire                   rst_n,   // Active-low asynchronous reset
    input  wire                   ena,     // Enable signal to start multiplication

    // PARAMETERIZED Input Ports
    // Flat bus for the NxN matrix: (N*N*WIDTH) total bits
    input  wire signed [N*N*WIDTH-1:0] matrix_a,
    // Flat bus for the Nx1 vector: (N*WIDTH) total bits
    input  wire signed [N*WIDTH-1:0]   vector_b,

    // PARAMETERIZED Output Ports
    // Flat bus for the Nx1 result: (N*WIDTH) total bits
    output reg  signed [N*WIDTH-1:0]   vector_c,
    output reg                         done     // High when the result is ready
);

    // --- INTERNAL PARAMETERS ---
    // Calculate the width for our loop counters
    localparam CNT_WIDTH = $clog2(N);
    // Calculate the width for the internal accumulator
    localparam ACCUM_WIDTH = (2 * WIDTH) + $clog2(N);

    // --- INTERNAL STORAGE ---
    // Baseline stores inputs internally. Consider if this is needed for power opt.
    reg signed [WIDTH-1:0]       mat_a [0:N-1][0:N-1];
    reg signed [WIDTH-1:0]       vec_b [0:N-1];
    reg signed [ACCUM_WIDTH-1:0] vec_c_internal [0:N-1]; // Wider for accumulation

    // --- FSM AND COUNTERS ---
    reg [1:0] state;
    localparam STATE_IDLE    = 2'b00;
    localparam STATE_LOAD    = 2'b01;
    localparam STATE_COMPUTE = 2'b10;
    localparam STATE_DONE    = 2'b11;

    // PARAMETERIZED loop counters
    reg [CNT_WIDTH-1:0] i, k;     // Loop indices for rows and inner product
    reg [CNT_WIDTH-1:0] row, col; // Loop iterators for loading/storing

    // --- POWER CONTROL / ENABLE SIGNALS (local register enables) ---
    // We create local enables that drive whether registers should update
    // on a given clock. This is a synthesis-friendly alternative to direct
    // gated-clock nets and lets synthesis tools infer clock-gating cells if supported.
    reg load_en;      // enable updating mat_a/vec_b/vec_c_internal during LOAD
    reg compute_en;   // enable performing MAC and updating vec_c_internal during COMPUTE
    reg pack_en;      // enable packing vector_c during DONE

    // Internal isolated operands for multiplier (to avoid switching when operands are zero)
    // These are combinational and selected by gating signals; multiplier sees zero when
    // we want it isolated.
    wire signed [WIDTH-1:0] mult_a;
    wire signed [WIDTH-1:0] mult_b;
    wire signed [2*WIDTH-1:0] mult_prod;

    // Operand isolation: only present operands to multiplier when compute_en && !zero_operand
    // We'll compute a small condition to avoid doing the multiplication (and toggling) when not needed.
    // Note: synthesizers may still implement a multiplier; this reduces toggles going into it.
    assign mult_a = (compute_en && (mat_a[i][k] != {WIDTH{1'b0}})) ? mat_a[i][k] : {WIDTH{1'b0}};
    assign mult_b = (compute_en && (vec_b[k] != {WIDTH{1'b0}})) ? vec_b[k] : {WIDTH{1'b0}};
    assign mult_prod = mult_a * mult_b;

    // --- SEQUENTIAL LOGIC ---
    // We use register enables inside procedural blocks to avoid unnecessary updates.
    // All sequential updates are still on posedge clk / negedge rst_n, but many are conditional
    // on small enables, preventing switching in registers/paths when idle.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // --- RESET STATE ---
            state <= STATE_IDLE;
            done  <= 1'b0;
            i     <= {CNT_WIDTH{1'b0}};
            k     <= {CNT_WIDTH{1'b0}};

            // Clear internal accumulators and arrays: do minimal necessary operations to get a known state
            // We keep the loops to clear vec_c_internal; mat_a/vec_b can remain X until a LOAD occurs.
            for (row = 0; row < N; row = row + 1) begin
                vec_c_internal[row] <= {ACCUM_WIDTH{1'b0}};
            end

            // ensure enables low after reset
            load_en    <= 1'b0;
            compute_en <= 1'b0;
            pack_en    <= 1'b0;
        end else begin
            // Default: deassert all local enables (they will be asserted by state transitions below)
            load_en    <= 1'b0;
            compute_en <= 1'b0;
            pack_en    <= 1'b0;

            // --- FSM LOGIC WITH POWER-AWARE ENABLING ---
            case (state)
                STATE_IDLE: begin
                    // Ensure done is low in idle
                    // Avoid toggling done except on state changes
                    if (done) done <= 1'b0;

                    if (ena) begin
                        // Prepare to load inputs. Turn on load_en only for one cycle to unpack inputs.
                        load_en <= 1'b1;

                        // Initialize counters with enables - these will update only because load_en=1
                        i <= {CNT_WIDTH{1'b0}};
                        k <= {CNT_WIDTH{1'b0}};

                        // Clear accumulators only when starting a new job (to avoid unnecessary clears while idle)
                        for (row = 0; row < N; row = row + 1) begin
                            vec_c_internal[row] <= {ACCUM_WIDTH{1'b0}};
                        end

                        state <= STATE_LOAD;
                    end
                end

                STATE_LOAD: begin
                    // Baseline loads inputs into internal registers.
                    // We do the same but only when load_en is asserted (above).
                    // Using load_en as register-enable prevents registers from updating on cycles
                    // where they shouldn't (reduces switching).
                    if (1'b1) begin // flow-control comment: this block runs but actual updates are done below
                        // Unpack matrix and vector into internal regs - do this in one go,
                        // but only when load_en is true (we set load_en for exactly one cycle on transition).
                        // Because we're inside a single always block with only clocked assignments,
                        // the effect is that mat_a/vec_b get new values now; when load_en=0 later they hold.
                        for (row = 0; row < N; row = row + 1) begin
                            for (col = 0; col < N; col = col + 1) begin
                                // Update internal matrix element only if load_en is logically true.
                                // This prevents mat_a from toggling when there is no new load.
                                if (load_en) begin
                                    mat_a[row][col] <= matrix_a[(row*N+col)*WIDTH +: WIDTH];
                                end
                            end
                            if (load_en) begin
                                vec_b[row] <= vector_b[row*WIDTH +: WIDTH];
                            end
                            // vec_c_internal already cleared on transition to LOAD (in IDLE), so no redundant clearing here.
                        end

                        // After unloading inputs, next state is COMPUTE
                        state <= STATE_COMPUTE;

                        // Turn on compute_en for the first MAC cycle immediately (gives continuous compute)
                        compute_en <= 1'b1;
                    end
                end

                STATE_COMPUTE: begin
                    // We perform one MAC per cycle, but only update the accumulator
                    // if compute_en is asserted. compute_en is asserted when we actually
                    // want to perform the operation; otherwise accumulators hold their values.
                    // Additionally, we apply operand isolation by feeding zeros to the multiplier
                    // when either operand is zero - this reduces toggling into the multiplier.

                    // Only write to the current accumulator when compute_en is true.
                    // compute_en will be true in all intended compute cycles (we keep it asserted
                    // while in COMPUTE state). For safety we still guard the update to minimize switching.
                    compute_en <= 1'b1;

                    // Read current accumulator into a temp-ish update: update only the target accumulator
                    // Other accumulators do not change, so only one accumulator toggles per cycle.
                    // The multiplication result is isolated by mult_a/mult_b selection above.
                    if (compute_en) begin
                        // If either operand is zero we skip adding mult_prod to avoid toggling the adder paths.
                        // mat_a[i][k] or vec_b[k] may be zero; we check that and only perform the add when necessary.
                        if ((mat_a[i][k] != {WIDTH{1'b0}}) && (vec_b[k] != {WIDTH{1'b0}})) begin
                            vec_c_internal[i] <= vec_c_internal[i] + {{(ACCUM_WIDTH-2*WIDTH){mult_prod[2*WIDTH-1]}}, mult_prod};
                        end else begin
                            // Skip update (retain previous value) - reduces switching in adder path
                            vec_c_internal[i] <= vec_c_internal[i];
                        end
                    end

                    // Loop control: increment k and i as baseline, but avoid toggling counters when we are at end.
                    if (k == N-1) begin
                        k <= {CNT_WIDTH{1'b0}};
                        if (i == N-1) begin
                            i <= {CNT_WIDTH{1'b0}};
                            // Move to DONE: enable packing on the next cycle
                            state <= STATE_DONE;
                            // Assert pack_en for one cycle so outputs get written once
                            pack_en <= 1'b1;
                            // Deassert compute_en so multiplier/accumulator activity stops
                            compute_en <= 1'b0;
                        end else begin
                            i <= i + 1;
                            // keep compute_en asserted for next compute cycle
                            compute_en <= 1'b1;
                        end
                    end else begin
                        k <= k + 1;
                        // keep compute_en asserted for next compute cycle
                        compute_en <= 1'b1;
                    end
                end

                STATE_DONE: begin
                    // Baseline packs the result vector and signals completion.
                    // We perform packing only when pack_en is asserted to avoid output toggles.
                    if (pack_en) begin
                        for (row = 0; row < N; row = row + 1) begin
                            // Truncate result when packing to the output width.
                            // Update output vector only in this packing cycle (minimizes switching).
                            vector_c[row*WIDTH +: WIDTH] <= vec_c_internal[row][WIDTH-1:0];
                        end
                        done <= 1'b1;
                        // Pack was one-time; clear pack_en and return to IDLE
                        pack_en <= 1'b0;
                        state <= STATE_IDLE;
                    end else begin
                        // Safety: ensure done is held high until external logic sees it or next idle transition resets it.
                        done <= 1'b1;
                        // Keep outputs steady (do not re-assign vector_c) to avoid unnecessary transitions.
                        state <= STATE_IDLE;
                    end
                end

                default: begin
                    state <= STATE_IDLE;
                end
            endcase
        end
    end

    // --- NOTES FOR SYNTHESIS / LOW-POWER TOOLS ---
    // 1) The per-state local enables (load_en, compute_en, pack_en) are used to limit register updates.
    //    Most synthesis tools will infer clock-enable style gating or may infer dedicated clock-gating cells
    //    if the target library supports them. This is preferred over explicit gated-clock nets in RTL.
    //
    // 2) Operand isolation: mult_a and mult_b are forced to zero unless compute_en and the operands themselves
    //    are non-zero. This reduces switching on the multiplier inputs and (depending on tool/implementation)
    //    may reduce the switching activity in the multiplier and adder paths.
    //
    // 3) We avoid clearing or re-writing arrays unless necessary (e.g., mat_a and vec_b are only updated during LOAD).
    //
    // 4) The accumulator updates are restricted to only the active accumulator element (vec_c_internal[i]).
    //    Other accumulators stay idle and do not toggle.
    //
    // 5) If your synthesis flow supports power-aware optimizations or clock-gating cell insertion,
    //    enable those features and the flow may replace the register-enables with physical gated-clocks.
    //
    // 6) Keep comments (you requested not to remove them) and don't remove the baseline behavior — the module
    //    remains functionally equivalent to the baseline implementation.

endmodule

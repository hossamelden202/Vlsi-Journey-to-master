// =================================================================
// DELIVERABLE QUESTION:
// Explain why the FSM's ability to check the button state *during*
// the debounce delay is critical for rejecting noise.
//
// YOUR ANSWER:
// Because it enters check state when it triggers that noisy button is zero so it take its time to validate the click
//
// =================================================================


module debouncer #(
    parameter DEBOUNCE_CYCLES = 5
)(
    input wire clk,
    input wire reset,
    input wire noisy_button,
    output wire clean_pulse
);

    // FSM states
    parameter IDLE = 2'b00, CHECK = 2'b01, PULSE = 2'b10;

    // Registers
    reg [1:0] state, state_next;
    reg [2:0] counter, counter_next;
    reg resultPulse;

    // Sequential logic
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            counter <= 3'b000;
            resultPulse <= 1'b0;
        end else begin
            state <= state_next;
            counter <= counter_next;
            
            // Output logic (1-cycle pulse)
            if (state_next == PULSE)
                resultPulse <= 1'b1;
            else
                resultPulse <= 1'b0;
        end
    end

    // Combinational logic for next state and counter update
    always @(*) begin
        // 🟢 Default assignments (avoid latches)
        state_next = state;
        counter_next = counter;

        case (state)
            IDLE: begin
                counter_next = 3'b000;
                if (noisy_button == 1'b0)
                    state_next = CHECK;
            end

            CHECK: begin
                if (noisy_button == 1'b1) begin
                    state_next = IDLE;
                    counter_next = 3'b000;
                end else begin
                    if (counter >= DEBOUNCE_CYCLES - 1) begin
                        state_next = PULSE;
                        counter_next = 3'b000;
                    end else begin
                        counter_next = counter + 1;
                    end
                end
            end

            PULSE: begin
                state_next = IDLE;
                counter_next = 3'b000;
            end

            default: begin
                state_next = IDLE;
                counter_next = 3'b000;
            end
        endcase
    end

    // Output assignment
    assign clean_pulse = resultPulse;

endmodule


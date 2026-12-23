// File: rtl/axi_credit_dma.sv
// Purpose: Credit-Flow DMA block (the actual chip design we will test)

module axi_credit_dma #(
    parameter MAX_CREDITS = 4
)(
    input  logic        clk,          // Heartbeat signal (clock)
    input  logic        rst_n,        // Restart button (0 = reset, 1 = run)

    // Input side (from sender)
    input  logic        s_valid,      // Sender says: "I have data to send"
    input  logic [31:0] s_data,       // 32-bit box of data from sender
    output logic        s_ready,      // We say: "I have a free token, send it!"

    // Credit return (from receiver)
    input  logic        credits_in,   // Receiver says: "I freed 1 slot, take 1 token back"

    // Output side (to receiver)
    output logic        m_valid,      // We say: "Here is valid data for you"
    output logic [31:0] m_data,       // 32-bit box of data going out

    // Live token count (makes waveforms easy to read)
    output logic [2:0]  credit_count  // Free tokens left (0 to 4)
);

    // A transfer happens ONLY when sender has data AND we have a free token
    wire accept_transfer = s_valid && s_ready;

    // Ready signal: we are ready ONLY when at least 1 token is left
    assign s_ready = (credit_count > 3'd0);

    // Update output data and token count on every rising clock beat (or reset)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Clean starting state: all 4 tokens ready, no output data yet
            credit_count <= MAX_CREDITS;
            m_valid      <= 1'b0;
            m_data       <= 32'd0;
        end else begin
            // 1. Forward data when both sides agree
            if (accept_transfer) begin
                m_valid <= 1'b1;
                m_data  <= s_data;
            end else begin
                m_valid <= 1'b0;
            end

            // 2. Update token count safely (stays between 0 and MAX_CREDITS)
            if (accept_transfer && !credits_in) begin
                credit_count <= credit_count - 3'd1;
            end else if (!accept_transfer && credits_in) begin
                if (credit_count < MAX_CREDITS) begin
                    credit_count <= credit_count + 3'd1;
                end
            end
            // If both happen or neither happens, credit_count stays unchanged
        end
    end

endmodule
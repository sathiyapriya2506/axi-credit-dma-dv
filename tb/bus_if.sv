// File: tb/bus_if.sv
// Purpose: Bundles all connecting wires between the testbench and the DMA chip

interface bus_if (
    input logic clk
);
    // Reset signal (0 = reset, 1 = run)
    logic        rst_n;

    // Input side (Testbench -> DMA)
    logic        s_valid;
    logic [31:0] s_data;
    logic        s_ready;

    // Credit return (Testbench -> DMA)
    logic        credits_in;

    // Output side (DMA -> Testbench)
    logic        m_valid;
    logic [31:0] m_data;

    // Live token count (DMA -> Testbench)
    logic [2:0]  credit_count;
endinterface
module full_computer_64bit (
    input wire clk,             // Hardware Clock Signal
    input wire rst,             // Global Reset Signal
    input wire [63:0] in_port,  // 64-bit Input Lines (Peripherals/Switches)
    output reg [63:0] out_port  // 64-bit Output Lines (Display Interface)
);

    // --- INTERNAL REGISTERS & SYSTEM MEMORY ---
    reg [5:0] pc;               // 6-bit Program Counter (Tracks instruction step)
    reg [63:0] accum;           // 64-bit Main Processing Accumulator
    reg [63:0] ram [0:63];      // Data RAM: 64 slots, each a full 64-bits wide
    wire [71:0] rom_data;       // 72-bit Instruction (8-bit Opcode + 64-bit Operand)

    // --- 64-BIT INSTRUCTION SET ARCHITECTURE (ISA) ---
    localparam LDA = 8'h01;     // Load Accumulator from RAM
    localparam STA = 8'h02;     // Store Accumulator into RAM
    localparam ADD = 8'h03;     // Add RAM content to Accumulator
    localparam SUB = 8'h04;     // Subtract RAM content from Accumulator
    localparam OUT = 8'h05;     // Blast Accumulator out to Output pins
    localparam INP = 8'h06;     // Read Input pins directly into Accumulator
    localparam JMP = 8'h07;     // Jump to target Address index

    // --- HARD-CODED BOOTLOADER / HARDWARE PROGRAM ---
    // This executes a 64-bit addition routine using live inputs
    assign rom_data = 
        (pc == 6'h00) ? {INP, 64'h00} : // Step 0: Read first 64-bit number from inputs
        (pc == 6'h01) ? {STA, 64'h20} : // Step 1: Cache it into RAM slot 32 (0x20)
        (pc == 6'h02) ? {INP, 64'h00} : // Step 2: Read second 64-bit number from inputs
        (pc == 6'h03) ? {ADD, 64'h20} : // Step 3: Add cached RAM slot 32 to current input
        (pc == 6'h04) ? {OUT, 64'h00} : // Step 4: Output the combined 64-bit sum
        (pc == 6'h05) ? {JMP, 64'h00} : // Step 5: Loop back to start indefinitely
        {8'h00, 64'h00};                // Fallback Empty Operation (NOP)

    // --- INSTRUCTION PIPELINE DECODER ---
    wire [7:0] opcode = rom_data[71:64];  
    wire [63:0] operand = rom_data[63:0]; 

    // --- EXECUTION ENGINE CLOCK CYCLE ---
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pc       <= 6'h00;
            accum    <= 64'h0000000000000000;
            out_port <= 64'h0000000000000000;
        end else begin
            case (opcode)
                LDA: accum <= ram[operand[5:0]]; // Masked address to fit memory array
                STA: ram[operand[5:0]] <= accum;
                ADD: accum <= accum + ram[operand[5:0]];
                SUB: accum <= accum - ram[operand[5:0]];
                OUT: out_port <= accum;
                INP: accum <= in_port;
                JMP: pc    <= operand[5:0] - 1'b1; // Adjust for upcoming sequential increment
                default: accum <= accum;
            endcase

            // Advance to next execution clock address
            pc <= pc + 1'b1;
        end
    end
endmodule


// -----------------------------------------------------------------
// MODULE 2: The Simulation Testbench (Feeds Virtual Electricity)
// -----------------------------------------------------------------
module system_testbench;

    reg clk;
    reg rst;
    reg [63:0] in_port;
    wire [63:0] out_port;

    // Instantiate your 64-bit hardware processor
    full_computer_64bit uut (
        .clk(clk),
        .rst(rst),
        .in_port(in_port),
        .out_port(out_port)
    );

    // Generate a repeating 10ns clock cycle pulse
    always #5 clk = ~clk;

    initial begin
        // Initialize lines and trigger hardware reboot pulse
        clk = 0;
        rst = 1;
        in_port = 64'h0;
        #10;
        rst = 0; // Release reset to let processor boot up

        // --- SIMULATION SEQUENCE ---
        
        // Cycle 1: Feed the first 64-bit number to the input pins
        in_port = 64'hFFFFFFFF00000005; 
        #20; // Allow time for INP and STA instructions to cycle
        
        // Cycle 2: Feed the second 64-bit number to the input pins
        in_port = 64'h00000000FFFFFFF0; 
        #20; // Allow time for INP and ADD processing instructions
        
        // Cycle 3: Capture the processed math output
        #10;
        $display("==========================================================");
        $display("🚀 BERRYOS HARDWARE EMULATION RESULT:");
        $display("Output Register (Hex): %h", out_port);
        $display("Output Register (Dec): %d", out_port);
        $display("==========================================================");
        
        $finish; // End execution simulation trace safely
    end
endmodule

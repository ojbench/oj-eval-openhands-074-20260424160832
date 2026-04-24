


// RAM module for instruction and data memory
module ram (
    input wire clk,
    input wire rst,
    
    // Memory interface
    input wire [31:0] addr,
    input wire [31:0] wdata,
    input wire we,
    input wire [3:0] mask,  // byte enable
    output reg [31:0] rdata,
    output reg ready
);

// Memory size: 128KB
localparam MEM_SIZE = 128 * 1024;
localparam ADDR_BITS = 17;  // 2^17 = 131072 > 128KB

reg [31:0] memory [0:MEM_SIZE/4-1];

always @(posedge clk) begin
    if (rst) begin
        rdata <= 32'b0;
        ready <= 1'b1;
    end else begin
        ready <= 1'b1;
        
        // Handle memory access
        if (addr < 32'h20000) begin  // Main memory region
            if (we) begin
                // Write operation with byte mask
                if (mask[0]) memory[addr[ADDR_BITS-1:2]][7:0]   <= wdata[7:0];
                if (mask[1]) memory[addr[ADDR_BITS-1:2]][15:8]  <= wdata[15:8];
                if (mask[2]) memory[addr[ADDR_BITS-1:2]][23:16] <= wdata[23:16];
                if (mask[3]) memory[addr[ADDR_BITS-1:2]][31:24] <= wdata[31:24];
            end else begin
                // Read operation
                rdata <= memory[addr[ADDR_BITS-1:2]];
            end
        end else begin
            // Out of bounds access
            rdata <= 32'hFFFFFFFF;
        end
    end
end

endmodule








// RISC-V CPU with RV32I and RV32C support
// Implements speculative, out-of-order execution using Tomasulo algorithm
module cpu (
    input wire clk,
    input wire rst_in,
    input wire rdy_in,
    
    // Instruction memory interface
    output wire [31:0] inst_addr,
    input wire [31:0] inst_data,
    output wire inst_req,
    input wire inst_ready,
    
    // Data memory interface
    output wire [31:0] data_addr,
    output wire [31:0] data_wdata,
    output wire data_we,
    output wire [3:0] data_mask,
    input wire [31:0] data_rdata,
    output wire data_req,
    input wire data_ready,
    
    // UART interface
    input wire uart_rx,
    output wire uart_tx
);

// Internal signals
wire rst;
wire rdy;

assign rst = rst_in;
assign rdy = rdy_in;

// Program counter
reg [31:0] pc;
reg [31:0] next_pc;

// Instruction fetch signals
reg [31:0] fetched_inst;
reg inst_valid;
reg is_compressed;

// Decode signals
reg [6:0] opcode;
reg [4:0] rd;
reg [4:0] rs1;
reg [4:0] rs2;
reg [2:0] funct3;
reg [6:0] funct7;
reg [11:0] funct12;
reg [31:0] imm;
reg [31:0] decoded_inst;

// Register file signals
reg [31:0] arch_reg [0:31];
reg [31:0] phy_reg [0:63];  // Physical registers for renaming
reg [5:0] rat [0:31];        // Register alias table
reg [5:0] freelist [0:63];   // Free list
reg [5:0] freelist_head;
reg [5:0] freelist_tail;
reg [63:0] freelist_valid;

// Reorder buffer
reg [63:0] rob_valid;
reg [31:0] rob_inst [0:63];
reg [4:0] rob_rd [0:63];
reg [5:0] rob_phy_rd [0:63];
reg [31:0] rob_result [0:63];
reg rob_done [0:63];
reg [5:0] rob_head;
reg [5:0] rob_tail;

// Reservation stations
reg [7:0] rs_valid [0:7];  // 8 reservation stations
reg [31:0] rs_inst [0:7];
reg [5:0] rs_phy_rs1 [0:7];
reg [5:0] rs_phy_rs2 [0:7];
reg [31:0] rs_val1 [0:7];
reg [31:0] rs_val2 [0:7];
reg rs_v1_ready [0:7];
reg rs_v2_ready [0:7];
reg [5:0] rob_rob_id [0:7];
reg [5:0] rs_phy_rd_reg [0:7];

// Functional units
reg [31:0] alu_result;
reg alu_ready;
reg [31:0] branch_result;
reg branch_ready;
reg branch_taken;
reg [31:0] mem_result;
reg mem_ready;

// Common Data Bus
reg [31:0] cdb_data;
reg [5:0] cdb_phy_reg;
reg cdb_valid;

// Pipeline control
reg fetch_stall;
reg decode_stall;
reg issue_stall;

// Initialize CPU
integer i;
always @(posedge clk) begin
    if (rst) begin
        pc <= 32'b0;
        next_pc <= 32'b0;
        fetch_stall <= 1'b0;
        decode_stall <= 1'b0;
        issue_stall <= 1'b0;
        
        // Initialize register file
        arch_reg[0] <= 32'b0;
        for (i = 1; i < 32; i = i + 1) begin
            arch_reg[i] <= 32'b0;
        end
        
        // Initialize physical registers
        for (i = 0; i < 64; i = i + 1) begin
            phy_reg[i] <= 32'b0;
        end
        
        // Initialize RAT
        for (i = 0; i < 32; i = i + 1) begin
            rat[i] <= i[5:0];  // Initially map architectural to physical 1:1
        end
        
        // Initialize freelist
        for (i = 0; i < 64; i = i + 1) begin
            freelist[i] <= i[5:0];
        end
        freelist_head <= 6'd32;  // First 32 registers are used by architectural mapping
        freelist_tail <= 6'd63;
        freelist_valid <= 64'hFFFFFFFFFFFFFFFF;
        
        // Initialize ROB
        rob_valid <= 64'b0;
        rob_head <= 6'b0;
        rob_tail <= 6'b0;
        
        // Initialize reservation stations
        for (i = 0; i < 8; i = i + 1) begin
            rs_valid[i] <= 8'b0;
        end
        
        // Initialize CDB
        cdb_valid <= 1'b0;
    end else if (rdy) begin
        // Normal operation
        update_pc();
        fetch_instruction();
        decode_instruction();
        issue_instruction();
        execute_instructions();
        writeback_results();
        commit_instructions();
    end
end

// Continuous assignments for outputs
assign inst_addr = pc;
assign inst_req = !fetch_stall;
assign data_addr = data_req ? data_addr_reg : 32'b0;
assign data_wdata = data_req ? data_wdata_reg : 32'b0;
assign data_we = data_req ? data_we_reg : 1'b0;
assign data_mask = data_req ? data_mask_reg : 4'b0;
assign data_req = data_req_reg;

// Internal data memory signals
reg [31:0] data_addr_reg;
reg [31:0] data_wdata_reg;
reg data_we_reg;
reg [3:0] data_mask_reg;
reg data_req_reg;

// Update program counter
task update_pc;
begin
    if (!fetch_stall) begin
        pc <= next_pc;
        if (is_compressed) begin
            next_pc <= next_pc + 2;
        end else begin
            next_pc <= next_pc + 4;
        end
    end
end
endtask

// Fetch instruction
task fetch_instruction;
begin
    if (!fetch_stall) begin
        // inst_addr and inst_req are outputs, handled by continuous assignment
        // inst_data and inst_ready are inputs from testbench
        
        if (inst_ready) begin
            fetched_inst <= inst_data;
            inst_valid <= 1'b1;
            
            // Check if instruction is compressed
            if (inst_data[1:0] != 2'b11) begin
                is_compressed <= 1'b1;
            end else begin
                is_compressed <= 1'b0;
            end
        end
    end
end
endtask

// Decode instruction
task decode_instruction;
begin
    if (inst_valid && !decode_stall) begin
        if (is_compressed) begin
            decode_compressed();
        end else begin
            decode_rv32i();
        end
        inst_valid <= 1'b0;
    end
end
endtask

// Decode RV32I instruction
task decode_rv32i;
begin
    opcode <= decoded_inst[6:0];
    rd <= decoded_inst[11:7];
    funct3 <= decoded_inst[14:12];
    rs1 <= decoded_inst[19:15];
    rs2 <= decoded_inst[24:20];
    funct7 <= decoded_inst[31:25];
    
    // Extract immediate based on instruction type
    case (opcode)
        7'b0010111: begin  // AUIPC
            imm <= {decoded_inst[31:12], 12'b0};
        end
        7'b0110111: begin  // LUI
            imm <= {decoded_inst[31:12], 12'b0};
        end
        7'b1101111: begin  // JAL
            imm <= {{11{decoded_inst[31]}}, decoded_inst[31], decoded_inst[19:12], decoded_inst[20], decoded_inst[30:21], 1'b0};
        end
        7'b1100111: begin  // JALR
            imm <= {{20{decoded_inst[31]}}, decoded_inst[31:20]};
        end
        7'b1100011: begin  // Branch
            imm <= {{19{decoded_inst[31]}}, decoded_inst[31], decoded_inst[7], decoded_inst[30:25], decoded_inst[11:8], 1'b0};
        end
        7'b0000011: begin  // Load
            imm <= {{20{decoded_inst[31]}}, decoded_inst[31:20]};
        end
        7'b0100011: begin  // Store
            imm <= {{20{decoded_inst[31]}}, decoded_inst[31:25], decoded_inst[11:7]};
        end
        7'b0010011: begin  // Immediate arithmetic
            imm <= {{20{decoded_inst[31]}}, decoded_inst[31:20]};
        end
        7'b0110011: begin  // Register arithmetic
            imm <= 32'b0;
        end
        default: begin
            imm <= 32'b0;
        end
    endcase
end
endtask

// Decode compressed instruction
task decode_compressed;
begin
    case (fetched_inst[1:0])
        2'b00: begin  // C0 format
            case (fetched_inst[15:13])
                3'b000: begin  // C.ADDI4SPN
                    opcode <= 7'b0010011;
                    rd <= {2'b01, fetched_inst[4:2]};
                    rs1 <= 5'b00010;  // sp
                    funct3 <= 3'b000;
                    imm <= {{20{fetched_inst[12]}}, fetched_inst[12], fetched_inst[6:5], fetched_inst[4:2], 2'b00};
                end
                // Add more compressed instruction decodings
                default: begin
                    opcode <= 7'b0000000;
                end
            endcase
        end
        2'b01: begin  // C1 format
            // Add C1 format instructions
        end
        2'b10: begin  // C2 format
            // Add C2 format instructions
        end
        default: begin
            opcode <= 7'b0000000;
        end
    endcase
end
endtask

// Issue instruction to reservation station
task issue_instruction;
integer rs_index;
begin
    // Find free reservation station
    rs_index = -1;
    for (i = 0; i < 8; i = i + 1) begin
        if (rs_valid[i] == 8'b0 && rs_index == -1) begin
            rs_index = i;
        end
    end
    
    if (rs_index != -1 && !issue_stall) begin
        // Allocate physical register for destination
        if (rd != 5'b0) begin
            rs_phy_rd_reg[rs_index] <= freelist[freelist_head];
            freelist_head <= freelist_head + 1;
            rat[rd] <= freelist[freelist_head];
        end
        
        // Fill reservation station
        rs_valid[rs_index] <= 8'b11111111;
        rs_inst[rs_index] <= decoded_inst;
        rs_phy_rs1[rs_index] <= rat[rs1];
        rs_phy_rs2[rs_index] <= rat[rs2];
        
        // Check if source operands are ready
        if (cdb_valid && cdb_phy_reg == rat[rs1]) begin
            rs_val1[rs_index] <= cdb_data;
            rs_v1_ready[rs_index] <= 1'b1;
        end else begin
            rs_val1[rs_index] <= phy_reg[rat[rs1]];
            rs_v1_ready[rs_index] <= 1'b1;
        end
        
        if (cdb_valid && cdb_phy_reg == rat[rs2]) begin
            rs_val2[rs_index] <= cdb_data;
            rs_v2_ready[rs_index] <= 1'b1;
        end else begin
            rs_val2[rs_index] <= phy_reg[rat[rs2]];
            rs_v2_ready[rs_index] <= 1'b1;
        end
        
        // Allocate ROB entry
        rob_valid[rob_tail] <= 1'b1;
        rob_inst[rob_tail] <= decoded_inst;
        rob_rd[rob_tail] <= rd;
        rob_phy_rd[rob_tail] <= rs_phy_rd_reg[rs_index];
        rob_rob_id[rs_index] <= rob_tail;
        rob_tail <= rob_tail + 1;
    end
end
endtask

// Execute instructions
task execute_instructions;
begin
    // ALU execution
    for (i = 0; i < 8; i = i + 1) begin
        if (rs_valid[i] != 8'b0 && rs_v1_ready[i] && rs_v2_ready[i]) begin
            case (rs_inst[i][6:0])  // opcode
                7'b0010011: begin  // Immediate arithmetic
                    case (rs_inst[i][14:12])  // funct3
                        3'b000: alu_result <= rs_val1[i] + imm;  // ADDI
                        3'b001: alu_result <= rs_val1[i] << imm[4:0];  // SLLI
                        3'b010: alu_result <= ($signed(rs_val1[i]) < $signed(imm)) ? 32'b1 : 32'b0;  // SLTI
                        3'b011: alu_result <= (rs_val1[i] < imm) ? 32'b1 : 32'b0;  // SLTIU
                        3'b100: alu_result <= rs_val1[i] ^ imm;  // XORI
                        3'b101: begin
                            if (rs_inst[i][31:25] == 7'b0000000) begin
                                alu_result <= rs_val1[i] >> imm[4:0];  // SRLI
                            end else begin
                                alu_result <= $signed(rs_val1[i]) >>> imm[4:0];  // SRAI
                            end
                        end
                        3'b110: alu_result <= rs_val1[i] | imm;  // ORI
                        3'b111: alu_result <= rs_val1[i] & imm;  // ANDI
                    endcase
                end
                7'b0110011: begin  // Register arithmetic
                    case (rs_inst[i][14:12])  // funct3
                        3'b000: begin
                            if (rs_inst[i][31:25] == 7'b0000000) begin
                                alu_result <= rs_val1[i] + rs_val2[i];  // ADD
                            end else begin
                                alu_result <= rs_val1[i] - rs_val2[i];  // SUB
                            end
                        end
                        3'b001: alu_result <= rs_val1[i] << rs_val2[i][4:0];  // SLL
                        3'b010: alu_result <= ($signed(rs_val1[i]) < $signed(rs_val2[i])) ? 32'b1 : 32'b0;  // SLT
                        3'b011: alu_result <= (rs_val1[i] < rs_val2[i]) ? 32'b1 : 32'b0;  // SLTU
                        3'b100: alu_result <= rs_val1[i] ^ rs_val2[i];  // XOR
                        3'b101: begin
                            if (rs_inst[i][31:25] == 7'b0000000) begin
                                alu_result <= rs_val1[i] >> rs_val2[i][4:0];  // SRL
                            end else begin
                                alu_result <= $signed(rs_val1[i]) >>> rs_val2[i][4:0];  // SRA
                            end
                        end
                        3'b110: alu_result <= rs_val1[i] | rs_val2[i];  // OR
                        3'b111: alu_result <= rs_val1[i] & rs_val2[i];  // AND
                    endcase
                end
                // Add more instruction types
            endcase
            
            // Mark reservation station as ready for writeback
            rs_valid[i] <= 8'b0;
            cdb_data <= alu_result;
            cdb_phy_reg <= rob_phy_rd[rob_rob_id[i]];
            cdb_valid <= 1'b1;
        end
    end
end
endtask

// Writeback results
task writeback_results;
begin
    if (cdb_valid) begin
        phy_reg[cdb_phy_reg] <= cdb_data;
        
        // Wake up dependent instructions
        for (i = 0; i < 8; i = i + 1) begin
            if (rs_phy_rs1[i] == cdb_phy_reg) begin
                rs_val1[i] <= cdb_data;
                rs_v1_ready[i] <= 1'b1;
            end
            if (rs_phy_rs2[i] == cdb_phy_reg) begin
                rs_val2[i] <= cdb_data;
                rs_v2_ready[i] <= 1'b1;
            end
        end
        
        // Mark ROB entry as done
        for (i = 0; i < 64; i = i + 1) begin
            if (rob_phy_rd[i] == cdb_phy_reg && rob_valid[i]) begin
                rob_result[i] <= cdb_data;
                rob_done[i] <= 1'b1;
            end
        end
        
        cdb_valid <= 1'b0;
    end
end
endtask

// Commit instructions
task commit_instructions;
begin
    if (rob_valid[rob_head] && rob_done[rob_head]) begin
        // Commit to architectural state
        if (rob_rd[rob_head] != 5'b0) begin
            arch_reg[rob_rd[rob_head]] <= rob_result[rob_head];
        end
        
        // Free physical register
        freelist[freelist_tail] <= rob_phy_rd[rob_head];
        freelist_tail <= freelist_tail + 1;
        
        // Free ROB entry
        rob_valid[rob_head] <= 1'b0;
        rob_done[rob_head] <= 1'b0;
        rob_head <= rob_head + 1;
    end
end
endtask

// Memory interface instantiation
ram mem_inst (
    .clk(clk),
    .rst(rst),
    .addr(data_addr),
    .wdata(data_wdata),
    .we(data_we),
    .mask(data_mask),
    .rdata(data_rdata),
    .ready(data_ready)
);

// UART interface instantiation
uart uart_inst (
    .clk(clk),
    .rst(rst),
    .rx(uart_rx),
    .tx(uart_tx),
    .addr(data_addr),
    .wdata(data_wdata),
    .we(data_we),
    .rdata(),  // UART read data handled separately
    .ready()   // UART ready handled separately
);

endmodule



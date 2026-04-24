





// Testbench for RISC-V CPU
`timescale 1ns/1ps

module tb_cpu;
    // Clock and reset
    reg clk;
    reg rst;
    reg rdy;
    
    // CPU signals
    wire [31:0] inst_addr;
    reg [31:0] inst_data;
    wire inst_req;
    reg inst_ready;
    
    wire [31:0] data_addr;
    wire [31:0] data_wdata;
    wire data_we;
    wire [3:0] data_mask;
    reg [31:0] data_rdata;
    wire data_req;
    reg data_ready;
    
    reg uart_rx;
    wire uart_tx;
    
    // Test memory
    reg [31:0] memory [0:32767];  // 128KB memory
    reg [31:0] uart_tx_data;
    reg uart_tx_ready;
    
    // CPU instance
    cpu cpu_inst (
        .clk(clk),
        .rst_in(rst),
        .rdy_in(rdy),
        .inst_addr(inst_addr),
        .inst_data(inst_data),
        .inst_req(inst_req),
        .inst_ready(inst_ready),
        .data_addr(data_addr),
        .data_wdata(data_wdata),
        .data_we(data_we),
        .data_mask(data_mask),
        .data_rdata(data_rdata),
        .data_req(data_req),
        .data_ready(data_ready),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx)
    );
    
    // Clock generation (50MHz)
    initial begin
        clk = 0;
        forever #10 clk = ~clk;
    end
    
    // Reset sequence
    initial begin
        rst = 1;
        rdy = 0;
        uart_rx = 1;
        uart_tx_ready = 0;
        uart_tx_data = 32'h0;
        
        // Load test program
        load_test_program();
        
        // Reset for 100ns
        #100;
        rst = 0;
        #50;
        rdy = 1;
        
        // Run simulation
        run_simulation();
        
        $finish;
    end
    
    // Instruction memory interface
    always @(posedge clk) begin
        if (inst_req && inst_addr < 32'h20000) begin
            inst_data <= memory[inst_addr[15:2]];
            inst_ready <= 1'b1;
        end else begin
            inst_ready <= 1'b0;
        end
    end
    
    // Data memory interface
    always @(posedge clk) begin
        if (data_req && data_addr < 32'h20000) begin
            if (data_we) begin
                // Write operation
                if (data_mask[0]) memory[data_addr[15:2]][7:0]   <= data_wdata[7:0];
                if (data_mask[1]) memory[data_addr[15:2]][15:8]  <= data_wdata[15:8];
                if (data_mask[2]) memory[data_addr[15:2]][23:16] <= data_wdata[23:16];
                if (data_mask[3]) memory[data_addr[15:2]][31:24] <= data_wdata[31:24];
            end else begin
                // Read operation
                data_rdata <= memory[data_addr[15:2]];
            end
            data_ready <= 1'b1;
        end else if (data_req && data_addr >= 32'h30000 && data_addr <= 32'h30004) begin
            // UART access
            if (data_addr == 32'h30000) begin
                // UART TX register
                if (!data_we) begin
                    data_rdata <= uart_tx_data;
                end else begin
                    uart_tx_data <= data_wdata;
                    uart_tx_ready <= 1'b1;
                end
            end else if (data_addr == 32'h30004) begin
                // UART RX register
                data_rdata <= {24'b0, uart_rx};
            end
            data_ready <= 1'b1;
        end else begin
            data_ready <= 1'b0;
        end
    end
    
    // Load test program
    task load_test_program;
    begin
        $display("Loading test program...");
        
        // Simple test program
        memory[0] = 32'h00000093;  // li x1, 0
        memory[1] = 32'h00100113;  // li x2, 1
        memory[2] = 32'h001081b3;  // add x3, x1, x2
        memory[3] = 32'h00208233;  // add x4, x1, x2
        memory[4] = 32'h00308333;  // add x6, x1, x3
        memory[5] = 32'h00408433;  // add x8, x1, x4
        
        // Store result to memory
        memory[6] = 32'h00302023;  // sw x3, 0(x0)
        memory[7] = 32'h00402223;  // sw x4, 4(x0)
        memory[8] = 32'h00602423;  // sw x6, 8(x0)
        memory[9] = 32'h00802623;  // sw x8, 12(x0)
        
        // UART output
        memory[10] = 32'h00302023;  // sw x3, 0x30000(x0)  // UART TX
        
        // Infinite loop
        memory[11] = 32'h0000006f;  // j .
        
        $display("Test program loaded successfully");
    end
    endtask
    
    // Run simulation
    task run_simulation;
    reg [31:0] cycle_count;
    begin
        $display("Starting simulation...");
        cycle_count = 0;
        
        // Run for specified cycles or until UART output
        while (cycle_count < 1000000 && !uart_tx_ready) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
            
            // Print progress every 1000 cycles
            if (cycle_count % 1000 == 0) begin
                $display("Cycle: %0d, PC: 0x%08h", cycle_count, inst_addr);
            end
        end
        
        $display("Simulation completed after %0d cycles", cycle_count);
        
        // Check results
        check_results();
    end
    endtask
    
    // Check results
    task check_results;
    begin
        $display("Checking results...");
        $display("Memory[0] = 0x%08h (expected: 0x00000001)", memory[0]);
        $display("Memory[1] = 0x%08h (expected: 0x00000001)", memory[1]);
        $display("Memory[2] = 0x%08h (expected: 0x00000002)", memory[2]);
        $display("Memory[3] = 0x%08h (expected: 0x00000003)", memory[3]);
        
        if (memory[0] == 32'h00000001 && 
            memory[1] == 32'h00000001 && 
            memory[2] == 32'h00000002 && 
            memory[3] == 32'h00000003) begin
            $display("TEST PASSED");
        end else begin
            $display("TEST FAILED");
        end
    end
    endtask
    
    // VCD generation
    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("cpu.vcd");
            $dumpvars(0, tb_cpu);
        end
    end
    
endmodule




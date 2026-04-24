

// UART module for I/O communication
module uart (
    input wire clk,
    input wire rst,
    
    // UART interface
    input wire rx,
    output wire tx,
    
    // CPU interface
    input wire [31:0] addr,
    input wire [31:0] wdata,
    input wire we,
    output reg [31:0] rdata,
    output reg ready
);

// UART base address is 0x30000
localparam UART_BASE = 32'h30000;
localparam UART_TX = 32'h30000;
localparam UART_RX = 32'h30004;

reg [7:0] tx_data;
reg tx_busy;
reg [7:0] rx_data;
reg rx_valid;

always @(posedge clk) begin
    if (rst) begin
        rdata <= 32'b0;
        ready <= 1'b1;
        tx_data <= 8'b0;
        tx_busy <= 1'b0;
        rx_data <= 8'b0;
        rx_valid <= 1'b0;
    end else begin
        ready <= 1'b1;
        
        if (we && addr == UART_TX) begin
            tx_data <= wdata[7:0];
            tx_busy <= 1'b1;
        end
        
        if (!tx_busy && addr == UART_TX) begin
            rdata <= {24'b0, tx_data};
        end
        
        if (addr == UART_RX) begin
            rdata <= {24'b0, rx_data};
        end
    end
end

// Simple UART TX implementation
assign tx = tx_busy ? tx_data[0] : 1'b1;

always @(posedge clk) begin
    if (tx_busy) begin
        tx_data <= {1'b1, tx_data[7:1]};
        if (tx_data == 8'b0) begin
            tx_busy <= 1'b0;
        end
    end
end

// Simple UART RX implementation
always @(posedge clk) begin
    if (!rx_valid) begin
        rx_data <= {rx, rx_data[7:1]};
        if (rx == 1'b0) begin
            rx_valid <= 1'b1;
        end
    end else begin
        if (rx == 1'b1) begin
            rx_valid <= 1'b0;
        end
    end
end

endmodule


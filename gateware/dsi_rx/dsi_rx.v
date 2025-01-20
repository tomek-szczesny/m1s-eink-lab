//
`include "../ice40_lib/clkdiv.v"
`include "../ice40_lib/uart_tx.v"
`include "../ice40_lib/fifo.v"

module top(
	input wire osc,

	input wire btn_0,
	input wire btn_1,
	input wire btn_2,
	input wire btn_3,
	
	input wire dsi_clk,
	input wire dsi_d0,
	input wire dsi_d1,
	input wire dsi_d2,
	input wire dsi_d3,
	input wire dsi_d0p,
	input wire dsi_d1p,
	input wire dsi_d2p,
	input wire dsi_d3p,
	input wire dsi_d0n,
	input wire dsi_d1n,
	input wire dsi_d2n,
	input wire dsi_d3n,

	output wire rx,

	output wire p_1,
	output wire p_2,
	output wire p_3,
	output wire p_4,
	output wire p_5,
	output wire p_6,
	output wire p_7,
	output wire p_8,
	output wire p_9,
	output wire p_10,
	output wire p_11,
	output wire p_12,
	output wire p_13,
	output wire p_14,
	output wire p_15,
	output wire p_16,
	output wire p_17,
	output wire p_18,
	output wire p_19,
	output wire p_20,
	output wire p_21,
	output wire p_22,
	output wire p_23,
	output wire p_24,
	output wire p_25,
	output wire p_26,
	output wire p_27,
	output wire p_28,
	output wire p_29,
	output wire p_30,
	output wire p_31,
	output wire p_32
);
wire [0:31] leds = {p_1, p_2, p_3, p_4, p_5, p_6, p_7, p_8, p_9, p_10, p_11, p_12, p_13, p_14, p_15, p_16, p_17, p_18, p_19, p_20, p_21, p_22, p_23, p_24, p_25, p_26, p_27, p_28, p_29, p_30, p_31, p_32};

wire gclk = ~dsi_clk;	// Global clock - DSI input clock is reversed


// UART TX init
// 2MHz Clock
wire uart_tx_osc;
clkdiv #(50) uart_tx_div (
	.in(osc),
	.out(uart_tx_osc)
);
// 2048*4B fifo
wire uart_tx_fifo_clko;
wire [7:0] uart_tx_fifo_datao;
wire [3:0] uart_tx_fifo_status;
fifo #(.n(8), .m(2048)) uart_tx_fifo (
	.clk (dclko[0] || btn_0),
	.data(do0),
	.clk_o(uart_tx_fifo_clko),
	.data_o(uart_tx_fifo_datao),
	.status(uart_tx_fifo_status)
);
// UART TX
uart_tx uart_tx (
	.clk(uart_tx_osc),
	.data(uart_tx_fifo_datao),
	.data_rdy(uart_tx_fifo_status[0]),
	.fetch(uart_tx_fifo_clko),
	.out(rx)
);

wire [7:0] do3, do2, do1, do0;
wire [31:0] dos;
assign dos = {do3, do2, do1, do0};
wire [3:0] dclko;
wire [3:0] offs;

// PHY level byte receivers, one per each DSI lane
dsi_ch dsi_chs[3:0] (
	.clk(gclk),
	.d({dsi_d3,   ~dsi_d2, dsi_d1,  dsi_d0}),
	.dp({dsi_d3p, dsi_d2p, dsi_d1p, dsi_d0p}),
	.dn({dsi_d3n, dsi_d2n, dsi_d1n, dsi_d0n}),
	.o ({do3,     do2,     do1,     do0}),
	.oclk(dclko),
	.off(offs)
);

// "Data funnel" collecting bytes from 4 sources
// round-robin fashion
reg [1:0] offctr = 0;
		



assign leds = {dsi_d3p, dsi_d3n, dsi_d2p, dsi_d2n, dsi_d1p, dsi_d1n, dsi_d0p, dsi_d0n};

endmodule

//------------------------------------------------------------------------------

module dsi_ch(
	input wire clk,
	input wire d,
	input wire dp,
	input wire dn,
	output reg [7:0] o,
	output reg oclk,	// Posedge should write data to fifo
	output reg off		// Output ff, toggles on each new byte
);

initial oclk <= 1;
initial off <= 0;

// States:
// 0: RX-Stop (LP-11)
// 1: RX-HS-Rqst (Received LP-01) - HS request
// 2: RX-HS-Prpr (Received LP-00) - HS prepare
// 3: RX-HS-Sync (waiting for 00011101, starting with posedge)
// 4: RX-HS - Receiving HS data, not recognized in DPHY specs
// 7: Power up - waiting for RX-Stop
reg [2:0] state = 7;

// bit pair counter
// Counts a number of bit pairs in the buffer
// Buffer should be copied to 'o' when it is full.
reg [1:0] bpc = 0; 

// Receiver buffer
// A dual 3:0 shift register for HS data
reg [7:0] rxb;

// Capturing HS data - always
// State machine advanced at posedge only
always @ (posedge clk)
begin
	rxb[7] <= rxb[5];
	rxb[5] <= rxb[3];
	rxb[3] <= rxb[1];
	rxb[1] <= d;

	if (state == 0 || state == 1)
	begin
		if (dp == 0 && dn == 1) state <= 1;
		if (dp == 0 && dn == 0) state <= 2;
		bpc <= 1'bx;
	end
	if (state == 2)
	begin
		// More preparations if necessary
		bpc <= 1'bx;
		state <= 3;
	end
	if (state == 3)
	begin
		if (rxb == 8'b00011101)
		begin
			state <= 4;
			bpc <= 0;
		end
	end
	if (state == 4)
	begin
		if (dp == 1 && dn == 1) state <= 0;
		bpc <= bpc + 1;
		if (bpc == 3)
		begin
			o <= rxb;
			oclk <= 0;
			off <= ~off;
		end
		else oclk <= 1;
	end
	if (state == 7)
	begin
		if (dp == 1 && dn == 1) state <= 0;
		bpc <= 1'bx;
	end
end

always @ (negedge clk)
begin
	rxb[6] <= rxb[4];
	rxb[4] <= rxb[2];
	rxb[2] <= rxb[0];
	rxb[0] <= d;
end




endmodule

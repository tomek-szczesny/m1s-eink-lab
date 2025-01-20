//
// A DSI clock receiver
// Advances a 32-bit counter on LEDs
// by Tomek Szczesny 2025
//

module top(
	input wire dsi_clk,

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

reg [31:0] counter = 0;
wire [0:31] leds = {p_1, p_2, p_3, p_4, p_5, p_6, p_7, p_8, p_9, p_10, p_11, p_12, p_13, p_14, p_15, p_16, p_17, p_18, p_19, p_20, p_21, p_22, p_23, p_24, p_25, p_26, p_27, p_28, p_29, p_30, p_31, p_32};

always @ (posedge dsi_clk)
begin
	counter = counter + 1;
end

assign leds = counter;

endmodule

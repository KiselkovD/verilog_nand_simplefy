`timescale 10ns / 1ns

// DUT: delay module
// This module instantiates a delay line and a NAND gate in feedback.
// It has input port 'Input' (1-bit) and output port 'Output' (8-bit, bit 0 reflects internal signal).
module delay (clk, rst, Input, Output);
  parameter UUID = 0;
  parameter NAME = "";
  input wire clk;
  input wire rst;

  input  wire [0:0] Input;
  output wire [7:0] Output;

  // Internal signals wires
  wire [0:0] wire_0;
  wire [0:0] wire_1;
  wire [0:0] wire_2;

  // Assign input directly to wire_0
  assign wire_0 = Input;

  // Delay line: delays wire_1 by one clock cycle
  TC_DelayLine # (.UUID(64'd141930147083145723 ^ UUID), .BIT_WIDTH(1)) DelayLine1_0 (
      .clk(clk), .rst(rst), .in(wire_1), .out(wire_2)
  );

  // NAND gate takes wires wire_2 and wire_0 as inputs, outputs wire_1
  TC_Nand # (.UUID(64'd204063528422501917 ^ UUID), .BIT_WIDTH(1)) Nand_1 (
      .in0(wire_2), .in1(wire_0), .out(wire_1)
  );

  // Output is zero-padded 7 bits plus wire_1 as LSB
  assign Output = {{7{1'b0}}, wire_1};

endmodule

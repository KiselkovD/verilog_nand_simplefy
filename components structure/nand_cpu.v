/*
Each function needs two implementation options in Verilog.
1) using existing modules with my instruction
2) using programming.
do it using `ifdef
only few modules dont need first way becouse they are basic:
nand
1 tick delay
*/

// Basic NAND gate
function nand_gate(input i1, i2);
    nand_gate = nand(i1, i2);
endfunction

// Basic DELAY gate
function automatic logic delay(input logic val);
    static logic prev_val = 1'b0;  // retains value between calls
    logic ret;

begin
    ret = prev_val;   // output previous step value
    prev_val = val;   // store current input for next step
    delay = ret;
end
endfunction

// --- simple gate ---

// NOT gate using NAND
function not_gate(input i);
    not_gate = nand_gate(i, i);
endfunction

// AND gate using NAND and NOT
function and_gate(input i1, i2);
    and_gate = not_gate(nand_gate(i1, i2));
endfunction

// NOR gate using NAND and NOT
function nor_gate(input i1, i2);
    nor_gate = not_gate(nand_gate(not_gate(i1), not_gate(i2)));
endfunction

// OR gate using NAND and NOT
function or_gate(input i1, i2);
    or_gate = nand_gate(not_gate(i1), not_gate(i2));
endfunction

// XOR gate using AND, OR, NAND
function xor_gate(input i1, i2);
    xor_gate = and_gate(nand_gate(i1, i2), or_gate(i1, i2));
endfunction

// XNOR gate as NOT of XOR
function xnor_gate(input i1, i2);
    xnor_gate = not_gate(xor_gate(i1, i2));
endfunction

// --- harder ---

// 3-input AND gate using 2-input AND gates
function and3_gate(input i1, i2, i3);
    and3_gate = and_gate(and_gate(i1, i2), i3);
endfunction

// 8-input AND gate using three 3-input AND gates and one 2-input AND gate
function and8_gate(input [1:8] i);
    and8_gate = and_gate(
                   and3_gate(i[1], i[2], i[3]),
                   and3_gate(i[4], i[5], i[6])
               ) & and_gate(i[7], i[8]);
endfunction

// 3-input OR gate using 2-input OR gates
function or3_gate(input i1, i2, i3);
    or3_gate = or_gate(or_gate(i1, i2), i3);
endfunction

// Byte-wise NOT (bitwise NOT of 8-bit input vector)
function automatic [7:0] byte_not(input [7:0] i);
    integer j;
    for (j = 0; j < 8; j = j + 1) begin
        byte_not[j] = not_gate(i[j]);
    end
endfunction

// Byte-wise OR of two 8-bit inputs
function automatic [7:0] byte_or(input [7:0] i, input [7:0] n);
    integer j;
    for (j = 0; j < 8; j = j + 1) begin
        byte_or[j] = or_gate(i[j], n[j]);
    end
endfunction

// Byte-wise AND of two 8-bit inputs
function automatic [7:0] byte_and(input [7:0] i, input [7:0] n);
    integer j;
    for (j = 0; j < 8; j = j + 1) begin
        byte_and[j] = and_gate(i[j], n[j]);
    end
endfunction

// AND of 1-bit with each bit of 8-bit vector
function automatic [7:0] bit_byte_and(input i1, input [7:0] n);
    integer j;
    for (j = 0; j < 8; j = j + 1) begin
        bit_byte_and[j] = and_gate(i1, n[j]);
    end
endfunction

// --- arifmetic ---

// Odd parity check (XOR of three inputs)
function odd_check(input i1, i2, i3);
    odd_check = xor_gate(i1, xor_gate(i2, i3));
endfunction

// Carry function for three inputs: OR of pairwise ANDs
function carry_gate(input i1, i2, i3);
    carry_gate = or3_gate(
                      and_gate(i1, i2),
                      and_gate(i1, i3),
                      and_gate(i2, i3)
                  );
endfunction

// 1-bit full adder: outputs sum and carry
function automatic void full_adder(
    input i1, i2, i3,
    output o_sum,
    output o_car
);
begin
    o_sum = odd_check(i1, i2, i3);
    o_car = carry_gate(i1, i2, i3);
end
endfunction

// 8-bit byte adder with carry-in and carry-out
function automatic void byte_adder(
    input car,
    input [7:0] i,
    input [7:0] n,
    output [7:0] o,
    output o_car
);
    reg carry;
    integer j;
    reg sum_bit, carry_out;

begin
    carry = car;
    for (j = 0; j < 8; j = j + 1) begin
        full_adder(i[j], n[j], carry, sum_bit, carry_out);
        o[j] = sum_bit;
        carry = carry_out;
    end
    o_car = carry;
end
endfunction

// Counter: increments or loads 8-bit value with load control
function automatic [7:0] counter(
    input load,
    input [7:0] i,
    inout [7:0] o
);
    reg [7:0] next_value;
begin
    // Compute next count value: if load=1 then input i else o+1
    next_value = byte_or(
                     bit_byte_and(load, i),
                     bit_byte_and(not_gate(load), 
                         byte_adder(1'b1, o, 8'b0)
                     )
                 );

    // Update register with load=1 and save=1 to latch next_value
    o = bite_reg(1'b1, 1'b1, next_value, o);

    counter = o;
end
endfunction

// SIGN_NEGATOR: computes two's complement negation of 8-bit input
function automatic [7:0] sign_negator(input [7:0] i);
    reg [7:0] inverted;
    reg [7:0] zero_vector = 8'b0;
    reg carry_in = 1'b1;
begin
    // bitwise NOT of input
    inverted = byte_not(i);
    // add 1 to complete two's complement negation
    sign_negator = byte_adder(carry_in, inverted, zero_vector);
end
endfunction


// --- memory ---

// SAVER: latch with initial output zero and delayed update
function saver(input sav, input val, inout o1);
begin
    if ($init) begin
        // Initialize output on first evaluation
        o1 = 0;
    end else begin
        // Update output with delay element behavior
        o1 = delay(or_gate(and_gate(sav, val), and_gate(not_gate(sav), o1)));
    end
end
endfunction

// BITE_REG: 8-bit register with load and saver latches per bit
function automatic [7:0] bite_reg(
    input load,
    input sav,
    input [7:0] i,
    inout [7:0] prev_o
);
    integer j;
    reg [7:0] result;
begin
    for (j = 0; j < 8; j = j + 1) begin
        // Update saver latch per bit with state held in prev_o[j]
        saver(sav, i[j], prev_o[j]);
        // Output bit masked by load signal
        result[j] = and_gate(prev_o[j], load);
    end
    bite_reg = result;
end
endfunction

// PROGRAM: maps 8-bit input through 256 decoders combined with weighted patterns
function automatic [7:0] program(input [7:0] i);
    reg [255:0] bite_decoded;
    reg [7:0] combined_output;
    reg [7:0] weight_patterns [0:255];
    integer idx, bit_pos;
begin
    // Decode input into 256 one-hot outputs
    bite_decoded = bite_decoder(i);

    // Initialize your weight patterns array here, example values (replace "..." with real weights)
    // Each entry is an 8-bit pattern associated with the corresponding decoded bit
    weight_patterns[0] = 8'b01100000; // corresponds to original (0,1,1,0,0,0,0,0)
    weight_patterns[1] = 8'b00100010; // example for next, and so on...
    // ...
    weight_patterns[255] = 8'b00000000; // placeholder, complete as needed

    combined_output = 8'b0;
    // Combine all decoded bits weighted by corresponding pattern with BIT_BYTE_AND and BYTE_OR logic
    for (idx = 0; idx < 256; idx = idx + 1) begin
        combined_output = byte_or(
                              combined_output,
                              bit_byte_and(bite_decoded[idx], weight_patterns[idx])
                          );
    end

    program = combined_output;
end
endfunction


// --- decoders ---

// 1-bit decoder: output 2-bit one-hot where o[0] = NOT(i1), o[1] = i1
function automatic [1:0] bit_decoder(input i1);
begin
    bit_decoder[0] = not_gate(i1);
    bit_decoder[1] = i1;
end
endfunction

// 3-bit decoder: outputs 8-bit one-hot decoding of 3 input bits
function automatic [7:0] three_bit_decoder(input i1, i2, i3);
    reg [1:0] dec1, dec2, dec3;
    integer idx;
    reg [7:0] result;
begin
    dec1 = bit_decoder(i1);
    dec2 = bit_decoder(i2);
    dec3 = bit_decoder(i3);

    // Generate all 8 output bits as AND3 of each bit combination
    for (idx = 0; idx < 8; idx = idx + 1) begin
        // Extract bit selections for decoders for current output bit
        // idx mapped as bits: dec1 bit = bit0 of idx, dec2 bit = bit1, dec3 bit = bit2 of idx
        result[idx] = and3_gate(dec1[idx[0]], dec2[(idx >> 1) & 1], dec3[(idx >> 2) & 1]);
    end

    three_bit_decoder = result;
end
endfunction

// 8-bit bite decoder: decodes 8 input bits into 256 one-hot outputs
function automatic [255:0] bite_decoder(input [7:0] i);
    reg [1:0] dec[7:0];   // Each bit decoded into 2 bits (NOT, direct)
    reg [255:0] result;
    integer idx;
    integer bit_pos;
    reg [7:0] pattern;
begin
    // Decode each input bit to 2-bit vector
    for (bit_pos = 0; bit_pos < 8; bit_pos = bit_pos + 1) begin
        dec[bit_pos] = bit_decoder(i[bit_pos]);
    end

    // Compose each of the 256 output bits by AND8 of chosen bits
    for (idx = 0; idx < 256; idx = idx + 1) begin
        for (bit_pos = 0; bit_pos < 8; bit_pos = bit_pos + 1) begin
            pattern[bit_pos] = dec[bit_pos][(idx >> bit_pos) & 1];
        end
        result[idx] = and8_gate(pattern);
    end

    bite_decoder = result;
end
endfunction

// Instruction decoder: decodes bits 7 and 8 of input vector with fixed 0 bit
function automatic [3:0] instruction_decoder(input [7:0] i);
    reg [3:0] decoded;
begin
    // Decode bits i[6], i[7], zero (note: Verilog indexing is zero-based)
    // Assuming i[7] and i[8] in pseudo are i[6] and i[7] in 0-based
    decoded = three_bit_decoder(i[6], i[7], 1'b0);
    instruction_decoder = decoded[3:0]; // Outputs o1..o4
end
endfunction

// --- final modules ---

// ALU: performs operation selected by 3-bit instr on byte inputs i and n
function automatic [7:0] alu(input [7:0] instr, input [7:0] i, input [7:0] n);
    reg [7:0] decoded_instr;
    reg [7:0] op_results [1:6];
    reg [7:0] result;
begin
    // Decode first 3 bits of instr to select operation (assuming instr[0], instr[1], instr[2])
    decoded_instr = three_bit_decoder(instr[0], instr[1], instr[2]);

    // Compute candidate operations
    op_results[1] = byte_or(i, n);                          // OR
    op_results[2] = byte_not(byte_and(i, n));               // NAND
    op_results[3] = byte_not(byte_or(i, n));                // NOR
    op_results[4] = byte_and(i, n);                         // AND
    op_results[5] = byte_adder(1'b0, i, n);                 // ADD
    op_results[6] = byte_adder(1'b0, i, sign_negator(n));   // SUB (ADD with negated n)

    // Combine selected operation results by weighted OR
    result = 8'b0;
    for (int idx = 1; idx <= 6; idx = idx + 1) begin
        result = byte_or(result, bit_byte_and(decoded_instr[idx-1], op_results[idx]));
    end

    alu = result;
end
endfunction

// CONDITION: computes condition output based on instr and i vectors
function automatic logic condition(input [7:0] instr, input [7:0] i);
    logic x;
    logic [7:0] decoded_instr;
begin
    // Compute OR of all bits of input vector i
    x = 1'b0;
    for (int idx = 0; idx < 8; idx++) begin
        x = or_gate(x, i[idx]);
    end

    // Decode first three bits of instr
    decoded_instr = three_bit_decoder(instr[0], instr[1], instr[2]);

    // Combine parts of the condition per original logic, simplified with intermediate signals
    condition = or_gate(
        and_gate(decoded_instr[0], not_gate(x)),
        or_gate(
            and_gate(decoded_instr[1], i[7]),
            or_gate(
                and_gate(decoded_instr[2], or_gate(not_gate(x), i[7])),
                or_gate(
                    and_gate(decoded_instr[3], 1'b1),
                    or_gate(
                        and_gate(decoded_instr[4], x),
                        or_gate(
                            and_gate(decoded_instr[5], not_gate(i[7])),
                            and_gate(decoded_instr[6], not_gate(or_gate(not_gate(x), i[7])))
                        )
                    )
                )
            )
        )
    );
end
endfunction

function automatic cpu();
    reg load;
    reg [7:0] x;
    reg [7:0] counter_out;
    reg [7:0] program_out;
    reg [3:0] instruction_decoded;
    reg [7:0] three_bit_dec_1_out;
    reg [7:0] three_bit_dec_2_out;

    reg [7:0] r1, r2, r3, r4, r5, r6;
    reg [7:0] r1_next, r2_next, r3_next, r4_next, r5_next, r6_next;

begin
    // Initialize load and x
    load = 1'b0;
    x = 8'b0;

    // Counters and program pipeline stages
    counter_out = counter(load, x, counter_out);
    program_out = program(counter_out);
    
    instruction_decoded = instruction_decoder(program_out);

    three_bit_dec_1_out = three_bit_decoder(counter_out[0], counter_out[1], counter_out[2]);
    three_bit_dec_2_out = three_bit_decoder(counter_out[3], counter_out[4], counter_out[5]);

    // Initialize registers at start or reset
    // (Assuming initial load=1 on first run to zero registers)
    if (load == 1'b0) begin
        r1 = bite_reg(1'b1, 1'b0, 8'b0, r1);
        r2 = bite_reg(1'b1, 1'b0, 8'b0, r2);
        r3 = bite_reg(1'b1, 1'b0, 8'b0, r3);
        r4 = bite_reg(1'b1, 1'b0, 8'b0, r4);
        r5 = bite_reg(1'b1, 1'b0, 8'b0, r5);
        r6 = bite_reg(1'b1, 1'b0, 8'b0, r6);
    end

    // Compute next values for registers

    r1_next = byte_or(
        bit_byte_and(instruction_decoded[2],
            byte_or(
                bit_byte_and(three_bit_dec_2_out[0], r1),
                byte_or(
                    bit_byte_and(three_bit_dec_2_out[1], r2),
                    byte_or(
                        bit_byte_and(three_bit_dec_2_out[2], r3),
                        byte_or(
                            bit_byte_and(three_bit_dec_2_out[3], r4),
                            byte_or(
                                bit_byte_and(three_bit_dec_2_out[4], r5),
                                bit_byte_and(three_bit_dec_2_out[5], r6)
                            )
                        )
                    )
                )
            )
        ),
        bit_byte_and(instruction_decoded[0], program_out)
    );

    r4_next = byte_or(
        bit_byte_and(instruction_decoded[2],
            byte_or(
                bit_byte_and(three_bit_dec_2_out[0], r1),
                byte_or(
                    bit_byte_and(three_bit_dec_2_out[1], r2),
                    byte_or(
                        bit_byte_and(three_bit_dec_2_out[2], r3),
                        byte_or(
                            bit_byte_and(three_bit_dec_2_out[3], r4),
                            byte_or(
                                bit_byte_and(three_bit_dec_2_out[4], r5),
                                bit_byte_and(three_bit_dec_2_out[5], r6)
                            )
                        )
                    )
                )
            )
        ),
        bit_byte_and(instruction_decoded[1], alu(program_out, r2, r3))
    );

    r2_next = byte_or(
        bit_byte_and(instruction_decoded[2], three_bit_dec_1_out[1]),
        bit_byte_and(instruction_decoded[2],
            byte_or(
                bit_byte_and(three_bit_dec_2_out[0], r1),
                byte_or(
                    bit_byte_and(three_bit_dec_2_out[1], r2),
                    byte_or(
                        bit_byte_and(three_bit_dec_2_out[2], r3),
                        byte_or(
                            bit_byte_and(three_bit_dec_2_out[3], r4),
                            byte_or(
                                bit_byte_and(three_bit_dec_2_out[4], r5),
                                bit_byte_and(three_bit_dec_2_out[5], r6)
                            )
                        )
                    )
                )
            )
        )
    );

    r3_next = byte_or(
        bit_byte_and(instruction_decoded[2], three_bit_dec_1_out[2]),
        bit_byte_and(instruction_decoded[2],
            byte_or(
                bit_byte_and(three_bit_dec_2_out[0], r1),
                byte_or(
                    bit_byte_and(three_bit_dec_2_out[1], r2),
                    byte_or(
                        bit_byte_and(three_bit_dec_2_out[2], r3),
                        byte_or(
                            bit_byte_and(three_bit_dec_2_out[3], r4),
                            byte_or(
                                bit_byte_and(three_bit_dec_2_out[4], r5),
                                bit_byte_and(three_bit_dec_2_out[5], r6)
                            )
                        )
                    )
                )
            )
        )
    );

    r5_next = byte_or(
        bit_byte_and(instruction_decoded[2], three_bit_dec_1_out[4]),
        bit_byte_and(instruction_decoded[2],
            byte_or(
                bit_byte_and(three_bit_dec_2_out[0], r1),
                byte_or(
                    bit_byte_and(three_bit_dec_2_out[1], r2),
                    byte_or(
                        bit_byte_and(three_bit_dec_2_out[2], r3),
                        byte_or(
                            bit_byte_and(three_bit_dec_2_out[3], r4),
                            byte_or(
                                bit_byte_and(three_bit_dec_2_out[4], r5),
                                bit_byte_and(three_bit_dec_2_out[5], r6)
                            )
                        )
                    )
                )
            )
        )
    );

    r6_next = byte_or(
        bit_byte_and(instruction_decoded[2], three_bit_dec_1_out[5]),
        bit_byte_and(instruction_decoded[2],
            byte_or(
                bit_byte_and(three_bit_dec_2_out[0], r1),
                byte_or(
                    bit_byte_and(three_bit_dec_2_out[1], r2),
                    byte_or(
                        bit_byte_and(three_bit_dec_2_out[2], r3),
                        byte_or(
                            bit_byte_and(three_bit_dec_2_out[3], r4),
                            byte_or(
                                bit_byte_and(three_bit_dec_2_out[4], r5),
                                bit_byte_and(three_bit_dec_2_out[5], r6)
                            )
                        )
                    )
                )
            )
        )
    );

    // Write to registers with load=0 and saver=appropriate (0 per original)
    r1 = bite_reg(1'b0, or_gate(and_gate(instruction_decoded[2], three_bit_dec_1_out[0]), instruction_decoded[0]), r1_next, r1);
    r2 = bite_reg(1'b0, and_gate(instruction_decoded[2], three_bit_dec_1_out[1]), r2_next, r2);
    r3 = bite_reg(1'b0, and_gate(instruction_decoded[2], three_bit_dec_1_out[2]), r3_next, r3);
    r4 = bite_reg(1'b0, or_gate(and_gate(instruction_decoded[2], three_bit_dec_1_out[3]), instruction_decoded[1]), r4_next, r4);
    r5 = bite_reg(1'b0, and_gate(instruction_decoded[2], three_bit_dec_1_out[4]), r5_next, r5);
    r6 = bite_reg(1'b0, and_gate(instruction_decoded[2], three_bit_dec_1_out[5]), r6_next, r6);

    // Compute load signal from instruction and condition
    load = and_gate(instruction_decoded[3], condition(program_out, x));

    // Update x from r1 output, as per original
    x = r1;

end
endfunction

`timescale 10ns / 1ns

module cpu_tb ();

    reg clk;
    reg rst;

    // Test data memory (loaded from hex text file)
    reg [7:0] mem [0:65535];
    reg [15:0] index;

    reg [1024*4:0] file_name;

    integer fd;
		integer done;
    integer code;      // fscanf return code
    reg [7:0] byte_val; // parsed byte value

    // DUT I/O signals
    wire [0:0] control_in;    // input enable signal to DUT (1-bit)
    reg [7:0] data_in;        // data to send to DUT (8-bit)
    wire [7:0] data_out;      // DUT output data
    wire control_out;         // DUT output enable

    // Instantiate DUT
    delay dut (
        .clk(clk),
        .rst(rst),
        .Input(control_in),
        .Output(data_out)
    );

    // Clock generation: 20ns period
    initial begin
        clk = 0;
        forever #1 clk = ~clk; // 10ns half period
    end

    // Reset generation: asserted for first 5 time units
    initial begin
        rst = 1'b1;
        #5 rst = 1'b0;
    end

    // Initialize memory by reading hex bytes from input file
    initial begin
        index = 0;
        data_in = 0;
				

        if (!$value$plusargs("INPUT_FILE=%s", file_name)) begin
            $display("No input file specified via INPUT_FILE plusarg");
            $finish;
        end

        fd = $fopen(file_name, "r");
        if (fd == 0) begin
            $display("Cannot open input file: %s", file_name);
            $finish;
        end

        // Read until EOF or memory full
        done = 0;
				while (!done && index < 65535 && !$feof(fd)) begin
						code = $fscanf(fd, "%2hhx ", byte_val);
						if (code == 1) begin
								mem[index] = byte_val;
								index = index + 1;
						end else begin
								// skip invalid character to avoid infinite loop when fscanf fails
								$fgetc(fd);
						end
						if (index == 65535) begin
								$display("Input file too large, max 65536 bytes");
								done = 1; // set flag to exit loop instead of using break
						end
				end
        $fclose(fd);
        index = 0; // reset index to start feeding inputs
    end

    // Control input enable: asserted if data_in is nonzero (simple heuristic)
    assign control_in = (data_in != 0) ? 1'b1 : 1'b0;

    // Provide next input byte on control_in positive edge, if not in reset
    always @(posedge control_in) begin
        if (!rst) begin
            data_in <= mem[index];
            index <= index + 1;
        end
    end

    // Display data_out when control_out is asserted at falling edge
    always @(negedge clk) begin
        if (control_out && !rst) begin
            $display("Received char 0x%h", data_out);
        end
        // Reset data_in to zero when control_in deasserted
        if (!control_in) begin
            data_in <= 8'b0;
        end
    end

    // Simple example: set control_out high when LSB of data_out is 1
    assign control_out = data_out[0];

endmodule

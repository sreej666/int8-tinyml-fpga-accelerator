`timescale 1ns / 1ps

module tb_tinyml_accelerator;

    reg               clk;
    reg               rst;
    reg               start;
    reg               in_wr_en;
    reg  [2:0]        in_wr_addr;
    reg  signed [7:0] in_wr_data;
    wire              done;
    wire [1:0]        pred_class;
    wire signed [7:0] max_score;

    tinyml_accelerator_top #(
        .INPUT_SIZE  (8),
        .HIDDEN_SIZE (16),
        .OUTPUT_SIZE (4),
        .SHIFT_L1    (7),
        .SHIFT_L2    (7)
    ) dut (
        .clk        (clk),
        .rst        (rst),
        .start      (start),
        .in_wr_en   (in_wr_en),
        .in_wr_addr (in_wr_addr),
        .in_wr_data (in_wr_data),
        .done       (done),
        .pred_class (pred_class),
        .max_score  (max_score)
    );

    // 100 MHz Clock (10 ns period)
    always #5 clk = ~clk;

    // 20 Test Samples (20 samples x 8 features = 160 bytes)
    reg signed [7:0] test_inputs [0:159];

    // Golden Reference Table (Class & Max Score from Python INT8 model)
    reg [1:0]        exp_class [0:19];
    reg signed [7:0] exp_score [0:19];

    integer s, i;
    integer cycle_count;
    integer pass_count;

    initial begin
        $dumpfile("waveform.vcd");
        $dumpvars(0, tb_tinyml_accelerator);

        $readmemh("../quantized_data/test_inputs.mem", test_inputs);

        // Initialize Golden Outputs (Samples 00 to 19)
        exp_class[0]  = 2'd0; exp_score[0]  = 8'sd38;
        exp_class[1]  = 2'd2; exp_score[1]  = 8'sd37;
        exp_class[2]  = 2'd3; exp_score[2]  = 8'sd22;
        exp_class[3]  = 2'd1; exp_score[3]  = 8'sd29;
        exp_class[4]  = 2'd3; exp_score[4]  = 8'sd64;
        exp_class[5]  = 2'd0; exp_score[5]  = 8'sd43;
        exp_class[6]  = 2'd1; exp_score[6]  = 8'sd35;
        exp_class[7]  = 2'd1; exp_score[7]  = 8'sd29;
        exp_class[8]  = 2'd0; exp_score[8]  = 8'sd41;
        exp_class[9]  = 2'd2; exp_score[9]  = 8'sd29;
        exp_class[10] = 2'd1; exp_score[10] = 8'sd28;
        exp_class[11] = 2'd3; exp_score[11] = 8'sd46;
        exp_class[12] = 2'd1; exp_score[12] = 8'sd35;
        exp_class[13] = 2'd1; exp_score[13] = 8'sd23;
        exp_class[14] = 2'd2; exp_score[14] = 8'sd57;
        exp_class[15] = 2'd2; exp_score[15] = 8'sd83;
        exp_class[16] = 2'd2; exp_score[16] = 8'sd38;
        exp_class[17] = 2'd2; exp_score[17] = 8'sd51;
        exp_class[18] = 2'd0; exp_score[18] = 8'sd39;
        exp_class[19] = 2'd0; exp_score[19] = 8'sd43;

        clk        = 1'b0;
        rst        = 1'b1;
        start      = 1'b0;
        in_wr_en   = 1'b0;
        in_wr_addr = 3'd0;
        in_wr_data = 8'sd0;
        pass_count = 0;

        #20 rst = 1'b0;
        #10;

        for (s = 0; s < 20; s = s + 1) begin
            // Stream 8 input features into accelerator buffer
            for (i = 0; i < 8; i = i + 1) begin
                @(posedge clk);
                in_wr_en   <= 1'b1;
                in_wr_addr <= i[2:0];
                in_wr_data <= test_inputs[(s * 8) + i];
            end
            @(posedge clk);
            in_wr_en <= 1'b0;

            // Trigger inference and measure exact clock cycles
            @(posedge clk);
            start       <= 1'b1;
            cycle_count  = 0;

            while (!done) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end

            if (pred_class === exp_class[s] && max_score === exp_score[s]) begin
                $display("Sample %02d | Pred Class = %0d (Exp %0d) | Score = %4d | Latency = %0d cycles (%0d ns) [PASS]",
                         s, pred_class, exp_class[s], max_score, cycle_count, cycle_count * 10);
                pass_count = pass_count + 1;
            end else begin
                $display("Sample %02d | Pred Class = %0d (Exp %0d) | Score = %4d (Exp %4d) [FAIL]",
                         s, pred_class, exp_class[s], max_score, exp_score[s]);
            end

            start <= 1'b0;
            #20;
        end

        $display("----------------------------------------------------------------------------------");
        if (pass_count == 20)
            $display("VERIFICATION SUMMARY: ALL %0d/20 SAMPLES PASSED (100%% BIT-EXACT MATCH)", pass_count);
        else
            $display("VERIFICATION SUMMARY: %0d/20 SAMPLES PASSED (%0d FAILED)", pass_count, 20 - pass_count);
        $display("----------------------------------------------------------------------------------");
        $finish;
    end

endmodule
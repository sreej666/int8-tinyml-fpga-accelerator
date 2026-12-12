`timescale 1ns / 1ps

module fpga_board_top (
    input  wire       clk,        // 100 MHz onboard oscillator
    input  wire       btnC,       // Center button: Start inference
    input  wire       btnU,       // Up button: Synchronous Reset
    input  wire [4:0] sw,         // SW[4:0]: Select test sample (0 to 19)
    output wire [1:0] led_class,  // LED[1:0]: Predicted motor fault class (0..3)
    output wire       led_done    // LED[15]: Inference done indicator
);

    // Preloaded Test Samples ROM (20 samples x 8 features)
    reg signed [7:0] sample_rom [0:159];
    initial begin
        $readmemh("../quantized_data/test_inputs.mem", sample_rom);
    end

    // Clamp switch selection to valid range [0..19]
    wire [4:0] sample_idx = (sw > 5'd19) ? 5'd19 : sw;

    // Loader FSM to stream 8 features into tinyml_accelerator_top
    localparam B_IDLE  = 2'd0,
               B_LOAD  = 2'd1,
               B_RUN   = 2'd2,
               B_DONE  = 2'd3;

    reg [1:0]        b_state;
    reg [2:0]        feat_idx;
    reg              wr_en;
    reg [2:0]        wr_addr;
    reg signed [7:0] wr_data;
    reg              accel_start;

    wire             accel_done;
    wire [1:0]       pred_class;
    wire signed [7:0] max_score;

    always @(posedge clk) begin
        if (btnU) begin
            b_state     <= B_IDLE;
            feat_idx    <= 3'd0;
            wr_en       <= 1'b0;
            wr_addr     <= 3'd0;
            wr_data     <= 8'sd0;
            accel_start <= 1'b0;
        end else begin
            case (b_state)
                B_IDLE: begin
                    wr_en       <= 1'b0;
                    accel_start <= 1'b0;
                    if (btnC) begin
                        feat_idx <= 3'd0;
                        b_state  <= B_LOAD;
                    end
                end

                B_LOAD: begin
                    wr_en   <= 1'b1;
                    wr_addr <= feat_idx;
                    wr_data <= sample_rom[(sample_idx * 8) + feat_idx];
                    if (feat_idx == 3'd7) begin
                        b_state <= B_RUN;
                    end else begin
                        feat_idx <= feat_idx + 3'd1;
                    end
                end

                B_RUN: begin
                    wr_en       <= 1'b0;
                    accel_start <= 1'b1;
                    if (accel_done) begin
                        b_state <= B_DONE;
                    end
                end

                B_DONE: begin
                    accel_start <= 1'b0;
                    if (!btnC) begin
                        b_state <= B_IDLE;
                    end
                end
            endcase
        end
    end

    tinyml_accelerator_top u_accel (
        .clk        (clk),
        .rst        (btnU),
        .start      (accel_start),
        .in_wr_en   (wr_en),
        .in_wr_addr (wr_addr),
        .in_wr_data (wr_data),
        .done       (accel_done),
        .pred_class (pred_class),
        .max_score  (max_score)
    );

    assign led_class = pred_class;
    assign led_done  = accel_done;

endmodule
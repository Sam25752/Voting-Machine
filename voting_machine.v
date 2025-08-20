`timescale 1ns / 1ps

//-------------------- Button Control --------------------
module buttonControl(
    input clk, reset, button,
    output reg valid_vote
);
    always @(posedge clk or posedge reset) begin
        if (reset)
            valid_vote <= 0;
        else if (button)
            valid_vote <= 1;
        else
            valid_vote <= 0;
    end
endmodule

//-------------------- Vote Logger --------------------
module voteLogger(
    input clk, reset, mode,
    input cand1_vote_valid, cand2_vote_valid, cand3_vote_valid, cand4_vote_valid,
    output reg [7:0] cand1_vote_recvd,
    output reg [7:0] cand2_vote_recvd,
    output reg [7:0] cand3_vote_recvd,
    output reg [7:0] cand4_vote_recvd
);
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            cand1_vote_recvd <= 0;
            cand2_vote_recvd <= 0;
            cand3_vote_recvd <= 0;
            cand4_vote_recvd <= 0;
        end
        else if (!mode) begin   // voting mode
            if (cand1_vote_valid) cand1_vote_recvd <= cand1_vote_recvd + 1;
            if (cand2_vote_valid) cand2_vote_recvd <= cand2_vote_recvd + 1;
            if (cand3_vote_valid) cand3_vote_recvd <= cand3_vote_recvd + 1;
            if (cand4_vote_valid) cand4_vote_recvd <= cand4_vote_recvd + 1;
        end
    end
endmodule

//-------------------- Mode Control --------------------
module modeControl(
    input clk, reset, mode,
    input valid_vote_casted,
    input [7:0] candidate1_vote, candidate2_vote, candidate3_vote, candidate4_vote,
    input candidate1_button_press, candidate2_button_press,
          candidate3_button_press, candidate4_button_press,
    output reg [7:0] leds
);
    always @(posedge clk or posedge reset) begin
        if (reset)
            leds <= 0;
        else if (mode) begin  // result mode
            leds <= candidate1_vote | candidate2_vote |
                    candidate3_vote | candidate4_vote;
        end
        else if (valid_vote_casted) begin  // voting mode
            leds <= {4'b0000,
                     candidate1_button_press,
                     candidate2_button_press,
                     candidate3_button_press,
                     candidate4_button_press};
        end
    end
endmodule

//-------------------- Top Voting Machine --------------------
module votingmachine(
    input clk, reset, mode, button1, button2, button3, button4,
    output [7:0] led
);

    wire valid_vote_1, valid_vote_2, valid_vote_3, valid_vote_4;
    wire [7:0] cand1_vote_recvd, cand2_vote_recvd, cand3_vote_recvd, cand4_vote_recvd;
    wire anyvalidvote;

    assign anyvalidvote = valid_vote_1 | valid_vote_2 | valid_vote_3 | valid_vote_4;

    buttonControl bc1(.clk(clk), .reset(reset), .button(button1), .valid_vote(valid_vote_1));
    buttonControl bc2(.clk(clk), .reset(reset), .button(button2), .valid_vote(valid_vote_2));
    buttonControl bc3(.clk(clk), .reset(reset), .button(button3), .valid_vote(valid_vote_3));
    buttonControl bc4(.clk(clk), .reset(reset), .button(button4), .valid_vote(valid_vote_4));

    voteLogger vl(.clk(clk), .reset(reset), .mode(mode),
                  .cand1_vote_valid(valid_vote_1),
                  .cand2_vote_valid(valid_vote_2),
                  .cand3_vote_valid(valid_vote_3),
                  .cand4_vote_valid(valid_vote_4),
                  .cand1_vote_recvd(cand1_vote_recvd),
                  .cand2_vote_recvd(cand2_vote_recvd),
                  .cand3_vote_recvd(cand3_vote_recvd),
                  .cand4_vote_recvd(cand4_vote_recvd));

    modeControl MC(.clk(clk), .reset(reset), .mode(mode),
                   .valid_vote_casted(anyvalidvote),
                   .candidate1_vote(cand1_vote_recvd),
                   .candidate2_vote(cand2_vote_recvd),
                   .candidate3_vote(cand3_vote_recvd),
                   .candidate4_vote(cand4_vote_recvd),
                   .candidate1_button_press(valid_vote_1),
                   .candidate2_button_press(valid_vote_2),
                   .candidate3_button_press(valid_vote_3),
                   .candidate4_button_press(valid_vote_4),
                   .leds(led));
endmodule

//-------------------- Testbench --------------------
module voting_test;
    reg clk, reset, mode, button1, button2, button3, button4;
    wire [7:0] led;

    votingmachine DUT(.clk(clk), .reset(reset), .mode(mode),
                      .button1(button1), .button2(button2),
                      .button3(button3), .button4(button4),
                      .led(led));

    initial begin
        clk = 0;
        forever #5 clk = ~clk;   // 10ns clock period
    end

     initial begin
    $dumpfile("votingmachine.vcd");
    $dumpvars(0,DUT);
end

    initial begin
        reset = 1; mode = 0; button1 = 0; button2 = 0; button3 = 0; button4 = 0;
        #10 reset = 0;

        // cast some votes
        #10 button1 = 1; #10 button1 = 0;
        #10 button2 = 1; #10 button2 = 0;
        #10 button3 = 1; #10 button3 = 0;
        #10 button4 = 1; #10 button4 = 0;

        // switch to result mode
        #20 mode = 1;

        #50 $finish;
    end


    initial
        $monitor($time,
                 " mode=%b b1=%b b2=%b b3=%b b4=%b led=%d",
                 mode, button1, button2, button3, button4, led);
endmodule

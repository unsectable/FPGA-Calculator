`define OP_ADD 8'b00000001 //A + B
`define OP_SUB 8'b00000010 //A - B
`define OP_MUL 8'b00000100 //A * B
`define OP_DIV 8'b00001000 //A / B
`define OP_SQR 8'b00010000 //A * A
`define OP_AND 8'b00100000 //A & B
`define OP_OR  8'b01000000 //A | B
`define OP_NEG 8'b10000000 //-A

module Calculator(Clk,KEY,SW,HEX0,HEX1,HEX2,HEX3,HEX4,HEX5);
    input wire Clk;          //50 MHz board clock
    input wire [3:0] KEY;    //assigned to the de-10's push buttons
    input wire [7:0] SW;     //assigned to the de-10's switches, 8 of them
    output reg [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;

    localparam SHOW_A      = 2'b00;
    localparam SHOW_B      = 2'b01;
    localparam PICK_OP     = 2'b10; //pick the operation by raising ONE of SW[7:0]
    localparam SHOW_RESULT = 2'b11;

    reg [1:0] state = SHOW_A;
    reg [7:0] OP = `OP_ADD; 
    reg [7:0] A = 0;
    reg [7:0] B = 0;

    wire Rst, Next, StoreA, StoreB;
    Buttons buttons_0(Clk, KEY, Rst, Next, StoreA, StoreB);

    wire ONE_SWITCH_UP;
    IsOneHot8 pick_check(SW, ONE_SWITCH_UP);

    //HEX4 alternates "-" and its digit when a negative number needs all five digits
    wire BLINK;
    Blinker blinker_0(Clk, BLINK);

    //master state machine
    always @(posedge Clk) begin
        if (Rst) begin
            state <= SHOW_A;
            OP <= `OP_ADD;
            A <= 8'b00000000;
            B <= 8'b00000000;
        end
        else begin
            if (state == PICK_OP && ONE_SWITCH_UP) OP <= SW;
            if (StoreA) A <= SW;
            if (StoreB) B <= SW;

            //storing a value also switches the view to it
            if (StoreB) state <= SHOW_B;
            else if (StoreA) state <= SHOW_A;
            else if (Next) begin
                if (state == PICK_OP) state <= SHOW_RESULT; //OP holds the last switch setting
                else state <= PICK_OP;                      //from A, B or a result, pick an operation
            end
        end
    end

    wire [15:0] A16, B16, RESULT;
    reg [15:0] SHOW;

    SignExtend8 ext_a(A, A16);
    SignExtend8 ext_b(B, B16);
    PerfOps ops_0(OP, A16, B16, RESULT);

    always @(*) begin
        if (state == SHOW_A) SHOW = A16;
        else if (state == SHOW_B) SHOW = B16;
        else SHOW = RESULT;
    end

    wire [3:0] N0, N1, N2, N3, N4;
    wire NEG;
    wire [6:0] NUM0, NUM1, NUM2, NUM3, NUM4, SYM;      //number and mode symbol
    wire [6:0] NAME0, NAME1, NAME2, NAME3, NAME4, NAME5; //operation name

    ToBCD to_decimal(SHOW, N0, N1, N2, N3, N4, NEG); //convert the result to a BCD + minus sign
    NumSSD number_display(N0, N1, N2, N3, N4, NEG, BLINK, NUM0, NUM1, NUM2, NUM3, NUM4);
    ModeSSD mode_display(state, OP, SYM);
    NameSSD op_name_display(OP, NAME0, NAME1, NAME2, NAME3, NAME4, NAME5);

    //action to take based on the state
    always @(*) begin
        if (state == PICK_OP)
            {HEX5, HEX4, HEX3, HEX2, HEX1, HEX0} = {NAME5, NAME4, NAME3, NAME2, NAME1, NAME0};
        else
            {HEX5, HEX4, HEX3, HEX2, HEX1, HEX0} = {SYM, NUM4, NUM3, NUM2, NUM1, NUM0};
    end
endmodule

module Buttons(Clk,KEY,Rst,Next,StoreA,StoreB);
    input wire Clk;
    input wire [3:0] KEY;
    output wire Rst, Next, StoreA, StoreB;
    wire [3:0] PRESSED;

    KeySync sync_0(Clk, KEY, PRESSED);
    RisingEdge edge_0(Clk, PRESSED[1], Next);

    assign Rst    = PRESSED[0];
    assign StoreB = PRESSED[2];
    assign StoreA = PRESSED[3];
endmodule

module KeySync(Clk,KEY,PRESSED);
    input wire Clk;
    input wire [3:0] KEY;
    output reg [3:0] PRESSED = 0;
    reg [3:0] first = 0;

    always @(posedge Clk) begin
        first <= ~KEY;
        PRESSED <= first;
    end
endmodule

module RisingEdge(Clk,IN,PULSE);
    input wire Clk, IN;
    output wire PULSE;
    reg last = 0;

    always @(posedge Clk) last <= IN;

    assign PULSE = IN & ~last;
endmodule

module Blinker(Clk,BLINK);
    input wire Clk;
    output wire BLINK;
    reg [24:0] count = 0;

    always @(posedge Clk) count <= count + 1;

    assign BLINK = count[24];
endmodule

module SignExtend8(IN,OUT);
    input wire [7:0] IN;
    output wire [15:0] OUT;

    assign OUT = {{8{IN[7]}}, IN};
endmodule

module IsOneHot8(IN,VALID);
    input wire [7:0] IN;
    output wire VALID;
    wire [3:0] BITS_SET; //how many bits of IN are set

    assign BITS_SET = IN[0] + IN[1] + IN[2] + IN[3] + IN[4] + IN[5] + IN[6] + IN[7];
    assign VALID = (BITS_SET == 1);
endmodule

module NameSSD(OP,HEX0,HEX1,HEX2,HEX3,HEX4,HEX5);
    input wire [7:0] OP; //one-hot
    output wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    reg [6:0] SEG0, SEG1, SEG2, SEG3, SEG4, SEG5;

    //letters
    parameter BLANK   = 7'b0000000;
    parameter UPPER_A = 7'b1110111;
    parameter LOWER_B = 7'b1111100;
    parameter UPPER_C = 7'b0111001;
    parameter LOWER_D = 7'b1011110;
    parameter UPPER_E = 7'b1111001;
    parameter UPPER_I = 7'b0110000;
    parameter UPPER_L = 7'b0111000;
    parameter LOWER_N = 7'b1010100;
    parameter UPPER_O = 7'b0111111;
    parameter LOWER_O = 7'b1011100;
    parameter UPPER_P = 7'b1110011;
    parameter LOWER_Q = 7'b1100111;
    parameter LOWER_R = 7'b1010000;
    parameter UPPER_S = 7'b1101101;
    parameter UPPER_U = 7'b0111110;
    parameter LOWER_V = 7'b0011100;
    parameter M_LEFT  = 7'b0110111; //left half of M
    parameter M_RIGHT = 7'b0000111; //right half of M

    always @(*) begin
        case (OP) //use the defined labels at the top 
            `OP_ADD: {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {UPPER_A, LOWER_D, LOWER_D, BLANK, BLANK, BLANK};   //"Add"
            `OP_SUB: {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {UPPER_S, UPPER_U, LOWER_B, BLANK, BLANK, BLANK};   //"SUb"
            `OP_MUL: {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {M_LEFT, M_RIGHT, UPPER_U, UPPER_L, BLANK, BLANK};  //"MUL"
            `OP_DIV: {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {LOWER_D, UPPER_I, LOWER_V, BLANK, BLANK, BLANK};   //"dIv"
            `OP_SQR: {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {UPPER_S, LOWER_Q, LOWER_R, BLANK, BLANK, BLANK};   //"Sqr" square
            `OP_AND: {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {UPPER_A, LOWER_N, LOWER_D, BLANK, BLANK, BLANK};   //"And"
            `OP_OR:  {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {UPPER_O, LOWER_R, BLANK, BLANK, BLANK, BLANK};     //"Or"
            `OP_NEG: {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {UPPER_C, LOWER_O, M_LEFT, M_RIGHT, UPPER_P, BLANK}; //"CoMP" compliment
            default: {SEG5, SEG4, SEG3, SEG2, SEG1, SEG0} = {UPPER_E, UPPER_R, UPPER_R, BLANK, BLANK, BLANK};       //not one-hot
        endcase
    end

    //displays are active low, like ToSSD
    assign HEX0 = ~SEG0;
    assign HEX1 = ~SEG1;
    assign HEX2 = ~SEG2;
    assign HEX3 = ~SEG3;
    assign HEX4 = ~SEG4;
    assign HEX5 = ~SEG5;
endmodule

module ModeSSD(VIEW,OP,HEX5);
    input wire [1:0] VIEW; 
    input wire [7:0] OP; 
    output wire [6:0] HEX5;
    reg [6:0] SEG;

    always @(*) begin
        if (VIEW == 2'b00) SEG = 7'b1110111;      //"A"
        else if (VIEW == 2'b01) SEG = 7'b1111100; //"b"
        else begin
            case (OP)
                `OP_ADD: SEG = 7'b1111000; //"t" add (closest to +)
                `OP_SUB: SEG = 7'b1000000; //"-" subtract
                `OP_MUL: SEG = 7'b1110110; //"H" multiply (big X)
                `OP_DIV: SEG = 7'b1010010; //"/" divide
                `OP_SQR: SEG = 7'b1100011; //upper box, superscript square
                `OP_AND: SEG = 7'b1010100; //"n" and (logical ^)
                `OP_OR:  SEG = 7'b0011100; //"u" or (logical v)
                `OP_NEG: SEG = 7'b1000100; //"¬" compliment
                default: SEG = 7'b0000000; //blank, not one-hot
            endcase
        end
    end

    assign HEX5 = ~SEG;
endmodule

module NumSSD(N0,N1,N2,N3,N4,NEG,BLINK,HEX0,HEX1,HEX2,HEX3,HEX4);
    input wire [3:0] N0, N1, N2, N3, N4;
    input wire NEG, BLINK;
    output wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4;
    wire used1, used2, used3, used4;

    assign used4 = |N4;
    assign used3 = used4 | (|N3);
    assign used2 = used3 | (|N2);
    assign used1 = used2 | (|N1);

    ToSSD ones_digit(N0, HEX0);

    DigitSlot tens_slot(N1,         used1,                 NEG,         HEX1);
    DigitSlot hundreds_slot(N2,     used2,                 NEG & used1, HEX2);
    DigitSlot thousands_slot(N3,    used3,                 NEG & used2, HEX3);
    DigitSlot ten_thousands_slot(N4, used4 & ~(NEG & BLINK), NEG & used3, HEX4);
endmodule

//one display of a number: digit N when SHOW_DIGIT, otherwise "-" when SHOW_MINUS, otherwise blank
module DigitSlot(N,SHOW_DIGIT,SHOW_MINUS,HEX);
    input wire [3:0] N;
    input wire SHOW_DIGIT, SHOW_MINUS;
    output reg [6:0] HEX;
    wire [6:0] DIGIT;

    parameter BLANK = 7'b1111111;
    parameter MINUS = 7'b0111111;

    ToSSD digit_ssd(N, DIGIT);

    always @(*) begin
        if (SHOW_DIGIT) HEX = DIGIT;
        else if (SHOW_MINUS) HEX = MINUS;
        else HEX = BLANK;
    end
endmodule

//double dabble algorithm adapted from ben eaters video
//https://www.youtube.com/watch?v=v3-a-zqKfgA
module ToBCD(IN,OUT0,OUT1,OUT2,OUT3,OUT4,NEG);
    input wire [15:0] IN;
    output wire [3:0] OUT0, OUT1, OUT2, OUT3, OUT4;
    output wire NEG;
    wire [15:0] MAG;
    wire [19:0] BCD [16:0];

    assign NEG = IN[15];
    Abs16 abs_0(IN, MAG);

    assign BCD[16] = 20'b0;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : stage
            DabbleStep step(BCD[i+1], MAG[i], BCD[i]);
        end
    endgenerate

    assign {OUT4, OUT3, OUT2, OUT1, OUT0} = BCD[0];
endmodule

//one double dabble step on five BCD digits
module DabbleStep(IN,BIT,OUT);
    input wire [19:0] IN;
    input wire BIT;
    output wire [19:0] OUT;
    wire [3:0] D0, D1, D2, D3, D4;

    Add3 a_0(IN[3:0],   D0);
    Add3 a_1(IN[7:4],   D1);
    Add3 a_2(IN[11:8],  D2);
    Add3 a_3(IN[15:12], D3);
    Add3 a_4(IN[19:16], D4);

    //shift left by one
    assign OUT = {D4[2:0], D3, D2, D1, D0, BIT};
endmodule

//double dabble corrector
module Add3(IN,OUT);
    input wire [3:0] IN;
    output reg [3:0] OUT;

    always @(*) begin
        if (IN >= 5) OUT = IN + 3;
        else OUT = IN;
    end
endmodule

module ToSSD(N,HEX);
    input wire [3:0] N;
    output wire [6:0] HEX;
    reg [6:0] SEG;

    always @(*) begin
        case (N)
            4'h0: SEG = 7'b0111111;
            4'h1: SEG = 7'b0000110;
            4'h2: SEG = 7'b1011011;
            4'h3: SEG = 7'b1001111;
            4'h4: SEG = 7'b1100110;
            4'h5: SEG = 7'b1101101;
            4'h6: SEG = 7'b1111101;
            4'h7: SEG = 7'b0000111;
            4'h8: SEG = 7'b1111111;
            4'h9: SEG = 7'b1101111;
            4'hA: SEG = 7'b1110111;
            4'hB: SEG = 7'b1111100; //"b"
            4'hC: SEG = 7'b0111001;
            4'hD: SEG = 7'b1011110; //"d"
            4'hE: SEG = 7'b1111001;
            4'hF: SEG = 7'b1110001;
        endcase
    end

    assign HEX = ~SEG;
endmodule

module PerfOps(OP,A,B,OUT);
    input wire [7:0] OP;
    input wire [15:0] A;
    input wire [15:0] B;
    output wire [15:0] OUT; //16 bit signed (two's complement) inputs and output
    wire [15:0] SUM, DIFFERENCE, PRODUCT, QUOTIENT, SQUARE, AND_BITS, OR_BITS, NEGATED; //result of each operation

    Add16 add_op(A, B, SUM);
    Sub16 sub_op(A, B, DIFFERENCE);
    Mul16 mul_op(A, B, PRODUCT);
    Div16 div_op(A, B, QUOTIENT);
    Mul16 sqr_op(A, A, SQUARE);
    And16 and_op(A, B, AND_BITS);
    Or16  or_op(A, B, OR_BITS);
    Comp  neg_op(A, NEGATED);

    //input i of the mux is picked by bit i of OP
    Mux8 pick_result(SUM, DIFFERENCE, PRODUCT, QUOTIENT, SQUARE, AND_BITS, OR_BITS, NEGATED, OP, OUT);
endmodule

module Mux8(IN0,IN1,IN2,IN3,IN4,IN5,IN6,IN7,S,OUT);
    input wire [15:0] IN0, IN1, IN2, IN3, IN4, IN5, IN6, IN7;
    input wire [7:0] S;
    output reg [15:0] OUT;

    always @(*) begin
        case (S)
            8'b00000001: OUT = IN0;
            8'b00000010: OUT = IN1;
            8'b00000100: OUT = IN2;
            8'b00001000: OUT = IN3;
            8'b00010000: OUT = IN4;
            8'b00100000: OUT = IN5;
            8'b01000000: OUT = IN6;
            8'b10000000: OUT = IN7;
            default:     OUT = 16'b0;
        endcase
    end
endmodule

module Mux2(IN0,IN1,S,OUT);
    input wire [15:0] IN0, IN1;
    input wire S;
    output reg [15:0] OUT;

    always @(*) begin
        if (S) OUT = IN1;
        else OUT = IN0;
    end
endmodule

module NegateIf(IN,NEG,OUT);
    input wire [15:0] IN;
    input wire NEG;
    output wire [15:0] OUT;
    wire [15:0] MINUS_IN;

    Comp c_0(IN, MINUS_IN);
    Mux2 m_0(IN, MINUS_IN, NEG, OUT);
endmodule

//OUT = |IN|
module Abs16(IN,OUT);
    input wire [15:0] IN;
    output wire [15:0] OUT;

    NegateIf n_0(IN, IN[15], OUT);
endmodule

//OUT = A*B
module Mul16(A,B,OUT);
    input wire [15:0] A;
    input wire [15:0] B;
    output wire [15:0] OUT;
    wire [15:0] ROW [15:0]; //ROW[i]: A if bit i of B is set
    wire [15:0] SUM [16:0]; //SUM[i]: total of ROW[0] .. ROW[i-1], each shifted into place

    assign SUM[0] = 16'b0;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : stage
            PartialProduct row_select(A, B[i], ROW[i]);
            Add16 row_adder(SUM[i], ROW[i] << i, SUM[i+1]);
        end
    endgenerate

    assign OUT = SUM[16];
endmodule

//one row of a multiplication: OUT = A if BIT is 1, 0 if BIT is 0
module PartialProduct(A,BIT,OUT);
    input wire [15:0] A;
    input wire BIT;
    output wire [15:0] OUT;

    assign OUT = BIT ? A : 16'b0;
endmodule


//OUT = A-B
module Sub16(A,B,OUT);
    input wire [15:0] A;
    input wire [15:0] B;
    output wire [15:0] OUT;
    wire [15:0] NEG_B;

    Comp c_0(B, NEG_B);
    Add16 a_0(A, NEG_B, OUT);
endmodule

//divide A/B (long division on |A| and |B|, quotient rounded toward zero)
//algorithm and code referenced and adapted from: "Integer division (unsigned) with remainder", Division algorithm, Wikipedia
//https://en.wikipedia.org/wiki/Division_algorithm#Integer_division_(unsigned)_with_remainder
module Div16(A,B,OUT);
    input wire [15:0] A;
    input wire [15:0] B;
    output wire [15:0] OUT;
    wire [15:0] UA, UB;     //|A| and |B|
    wire [15:0] Q;          //quotient of |A| / |B|
    wire [15:0] R [16:0];   //R[i]: remainder once bits 15 down to i of UA are brought down

    Abs16 abs_a(A, UA);
    Abs16 abs_b(B, UB);

    //long division, starting from zero and bringing down UA from the top bit
    assign R[16] = 16'b0;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : stage
            DivStep step(R[i+1], UA[i], UB, R[i], Q[i]);
        end
    endgenerate

    //the quotient is negative when exactly one of A and B is
    NegateIf neg_q(Q, A[15] ^ B[15], OUT);
endmodule

//one long division step: bring BIT down into the remainder, then subtract the divisor if it fits
//Q is the quotient bit, 1 when the divisor was subtracted
module DivStep(REM_IN,BIT,DIVISOR,REM_OUT,Q);
    input wire [15:0] REM_IN, DIVISOR;
    input wire BIT;
    output wire [15:0] REM_OUT;
    output wire Q;
    wire [15:0] SHIFTED, DIFF;

    assign SHIFTED = {REM_IN[14:0], BIT};
    Sub16 s_0(SHIFTED, DIVISOR, DIFF);
    AtLeast16 ge_0(SHIFTED, DIVISOR, DIFF, Q);
    Mux2 m_0(SHIFTED, DIFF, Q, REM_OUT);
endmodule

//GE = 1 when A >= B as unsigned values, given DIFF = A - B
//A >= B exactly when A - B does not borrow out of the top bit
module AtLeast16(A,B,DIFF,GE);
    input wire [15:0] A, B, DIFF;
    output wire GE;
    wire A_TOP, B_TOP, DIFF_TOP, BORROW;

    assign A_TOP = A[15];
    assign B_TOP = B[15];
    assign DIFF_TOP = DIFF[15];

    assign BORROW = (~A_TOP & B_TOP) | (~(A_TOP ^ B_TOP) & DIFF_TOP);
    assign GE = ~BORROW;
endmodule

//two's compliment of a
module Comp(A,OUT);
    input wire [15:0] A;
    output wire [15:0] OUT;

    Add16 a_0(~A, 16'd1, OUT);
endmodule

//OUT = A&B (logical bitwise and)
module And16(A,B,OUT);
    input wire [15:0] A;
    input wire [15:0] B;
    output wire [15:0] OUT;

    assign OUT = A & B;
endmodule

//OUT = A|B (logcal bitwise or)
module Or16(A,B,OUT);
    input wire [15:0] A;
    input wire [15:0] B;
    output wire [15:0] OUT;

    assign OUT = A | B;
endmodule

//perform OUT = A+B (16 bit ripple carry)
module Add16(A,B,OUT);
    input wire [15:0] A;
    input wire [15:0] B;
    output wire [15:0] OUT;
    wire [16:0] C; //carry chain

    assign C[0] = 1'b0;

    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : column
            Add1 bit_adder(A[i], B[i], C[i], OUT[i], C[i+1]);
        end
    endgenerate
endmodule

//perform A+B+CIN (full adder)
module Add1(A,B,CIN,S,COUT);
    input wire A, B, CIN;
    output wire S, COUT;

    assign S = A ^ B ^ CIN;
    assign COUT = (A & B) | (CIN & (A | B));
endmodule
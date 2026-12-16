// Slave Control Unit: IDLE -> LOAD -> SHIFT -> BYTE_END
// Ngo ra theo trang thai (Moore): busy, miso_oe
// Ngo ra tren mui ten chuyen trang thai (Mealy):
//   ld_tx, clr_cnt, sh_rx, sh_tx, latch_rx, set_err
//
//   E0 : IDLE  -> IDLE  : ss_act = 0
//   E1 : IDLE  -> LOAD  : ss_act = 1
//   E2 : LOAD  -> SHIFT : ss_act = 1               / ld_tx, clr_cnt
//   E3 : LOAD  -> IDLE  : ss_act = 0               / ld_tx, clr_cnt
//   E4 : SHIFT -> SHIFT : sclk_rise & !last_bit    / sh_rx
//   E5 : SHIFT -> SHIFT : sclk_fall                / sh_tx
//   E6 : SHIFT -> BEND  : sclk_rise & last_bit     / sh_rx, latch_rx
//   E7 : SHIFT -> IDLE  : ss_act = 0               / set_err = !cnt_zero
//   E8 : BEND  -> LOAD  : sclk_fall & ss_act
//   E9 : BEND  -> IDLE  : ss_act = 0
//   E10: BEND  -> BEND  : con lai
//   (ss_act = 0 luon duoc uu tien cao nhat)
module slave_ctrl (
    input  wire       clk,
    input  wire       rst_n,
    // trang thai tu slave_datapath
    input  wire       ss_act,
    input  wire       sclk_rise,
    input  wire       sclk_fall,
    input  wire       last_bit,
    input  wire       cnt_zero,
    // dieu khien slave_datapath
    output reg        ld_tx,
    output reg        clr_cnt,
    output reg        sh_rx,
    output reg        sh_tx,
    output reg        latch_rx,
    output reg        set_err,
    // trang thai
    output reg        busy,
    output reg        miso_oe,
    output wire [1:0] state_o
);

    localparam IDLE = 2'b00, LOAD = 2'b01, SHIFT = 2'b10, BEND = 2'b11;

    reg [1:0] state, next_state;
    assign state_o = state;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) state <= IDLE;
        else        state <= next_state;
    end

    always @(*) begin
        next_state = state;
        ld_tx    = 1'b0;  clr_cnt  = 1'b0;
        sh_rx    = 1'b0;  sh_tx    = 1'b0;
        latch_rx = 1'b0;  set_err  = 1'b0;
        busy     = 1'b1;  miso_oe  = 1'b1;

        case (state)
            IDLE: begin
                busy    = 1'b0;
                miso_oe = 1'b0;
                if (ss_act) next_state = LOAD;                 // E1
            end

            LOAD: begin
                miso_oe = 1'b0;          // tx_shift chua nap xong
                ld_tx   = 1'b1;
                clr_cnt = 1'b1;
                if (ss_act) next_state = SHIFT;                // E2
                else        next_state = IDLE;                 // E3
            end

            SHIFT: begin
                if (!ss_act) begin                             // E7
                    set_err    = ~cnt_zero;
                    next_state = IDLE;
                end else if (sclk_rise) begin
                    sh_rx = 1'b1;                              // E4
                    if (last_bit) begin                        // E6
                        latch_rx   = 1'b1;
                        next_state = BEND;
                    end
                end else if (sclk_fall) begin
                    sh_tx = 1'b1;                              // E5
                end
            end

            BEND: begin
                if (!ss_act)        next_state = IDLE;         // E9
                else if (sclk_fall) next_state = LOAD;         // E8
            end

            default: next_state = IDLE;
        endcase
    end

endmodule


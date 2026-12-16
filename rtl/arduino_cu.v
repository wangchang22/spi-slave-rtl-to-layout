// Arduino Control Unit (SPI Master): IDLE -> START -> WAIT -> FIN
// Mo phong thao tac SPI.transfer() cua Arduino Uno o vai tro Master.
module arduino_cu (
    input  wire clk,
    input  wire rst_n,
    input  wire start_tx,     // xung bat dau tu ben ngoai
    input  wire dp_done,      // arduino_dp da xong 8 bit
    output reg  load,         // xung 1 chu ky cho arduino_dp
    output reg  busy,
    output reg  done          // xung 1 chu ky khi xong khung
);

    localparam IDLE = 2'b00, START = 2'b01, WAIT = 2'b10, FIN = 2'b11;

    reg [1:0] state, next_state;

    always @(*) begin
        next_state = state;
        case (state)
            IDLE:  if (start_tx) next_state = START;
            START: next_state = WAIT;
            WAIT:  if (dp_done) next_state = FIN;
            FIN:   next_state = IDLE;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            load  <= 1'b0;
            busy  <= 1'b0;
            done  <= 1'b0;
        end else begin
            state <= next_state;
            load  <= 1'b0;
            done  <= 1'b0;
            case (next_state)
                IDLE:  busy <= 1'b0;
                START: begin load <= 1'b1; busy <= 1'b1; end
                WAIT:  busy <= 1'b1;
                FIN:   begin done <= 1'b1; busy <= 1'b0; end
            endcase
        end
    end

endmodule


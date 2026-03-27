module alu #(
parameter DATA_WIDTH = 16,
parameter HI = DATA_WIDTH - 1
)
(
    input [2:0] oc,
    input [HI:0] a,
    input [HI:0] b,
    output reg [HI:0] f
);


localparam add_oc = 3'b000;
localparam sub_oc = 3'b001;
localparam mul_oc = 3'b010;
localparam div_oc = 3'b011;
localparam not_oc = 3'b100;
localparam xor_oc = 3'b101;
localparam or_oc = 3'b110;
localparam and_oc = 3'b111;

always @(*) begin
    case (oc)
        add_oc : f = a + b;
        sub_oc : f = a - b;
        mul_oc : f = a * b;
        div_oc : f = a / b;
        not_oc : f = ~a; 
        xor_oc : f = a ^ b;
        or_oc  : f = a | b;
        and_oc : f = a & b;  
    endcase
end
    
endmodule
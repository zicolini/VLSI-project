module cpu #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16,
    parameter ADDR_HI = ADDR_WIDTH -1 ,
    parameter DATA_HI = DATA_WIDTH - 1
) (
    input clk,
    input rst_n,
    input [DATA_HI:0] mem_in,
    input [DATA_HI:0] in,
    output reg mem_we,
    output reg [ADDR_HI:0] mem_addr,
    output reg [DATA_HI:0] mem_data,
    output [DATA_HI:0] out,
    output [ADDR_HI:0] pc,
    output [ADDR_HI:0] sp
);

reg [DATA_HI:0] out_reg, out_next;
reg [3:0] state_reg, state_next;

assign out = out_reg;
//assign pc = PC.out;
//assign sp = SP.out;

localparam start =       4'b0000;
localparam fetch1 =      4'b0001;
localparam fetch2 =      4'b0010;
localparam decode =      4'b0011;
localparam out_a_state = 4'b0100;
localparam load_b =      4'b0101;
localparam load_c =      4'b0110;
localparam load_b_ind =  4'b0111;
localparam load_c_ind =  4'b1000;
localparam save =        4'b1001;
localparam out_b_state = 4'b1010;
localparam out_c_state = 4'b1011;
localparam end_state =   4'b1100;
localparam out_a_ind =   4'b1101;
localparam out_b_ind =   4'b1110;
localparam out_c_ind =   4'b1111;

localparam MOV = 4'b0000;
localparam IN = 4'b0111;
localparam OUT = 4'b1000;
localparam ADD = 4'b0001;
localparam SUB = 4'b0010;
localparam MUL = 4'b0011;
localparam DIV = 4'b0100;
localparam STOP = 4'b1111;

reg [ADDR_HI:0] pc_in;
reg pc_ld, pc_inc;
register #(ADDR_WIDTH) PC(
    .clk(clk),
    .rst_n(rst_n),
    .in(pc_in),
    .ld(pc_ld),
    .inc(pc_inc),
    .out(pc) 
);

reg[ADDR_HI:0] sp_in;
reg sp_ld, sp_inc, sp_dec;
register #(ADDR_WIDTH) SP(
    .clk(clk),
    .rst_n(rst_n),
    .ld(sp_ld),
    .inc(sp_inc),
    .dec(sp_dec),
    .in(sp_in),
    .out(sp)
);

reg [2*DATA_WIDTH-1 : 0 ] ir_in;
reg ir_ld;
wire [2*DATA_WIDTH-1 : 0 ] ir;
register #(2*DATA_WIDTH) IR (
    .clk(clk),
    .rst_n(rst_n),
    .in(ir_in),
    .ld(ir_ld),
    .out(ir)
);

reg [DATA_HI : 0] a_in;
reg a_ld;
wire [DATA_HI:0] a;
register #(DATA_WIDTH) A (
    .clk(clk),
    .rst_n(rst_n),
    .in(a_in),
    .ld(a_ld),
    .out(a)
);

reg [2:0] alu_oc;
wire [DATA_HI:0] alu;
alu #(DATA_WIDTH) ALU (
    .oc(alu_oc),
    .a(mem_in),
    .b(a),
    .f(alu)   
);

always @(posedge clk, negedge rst_n) begin
    if(!rst_n) begin
        state_reg <= start;    
        out_reg <= 0; 
    end

    else begin
        out_reg <= out_next;
        state_reg <=state_next;
    end
    
end

always @(*) begin
    state_next = state_reg;
    out_next = out_reg;
    pc_inc = 1'b0;
    a_in = 0;
    a_ld = 0;
    mem_we = 0;
    sp_ld = 0; //vrati na nulu posle
    sp_in = 0;
    pc_ld = 0;
    ir_in = 0;
    ir_ld = 1'b0;
    pc_in = 0;
    pc_ld= 0;
    alu_oc = 0;
    mem_data = 0;
    mem_addr = 0;

    case (state_reg)

        start: begin
            state_next = fetch1;
            pc_in = 8;
            pc_ld = 1'b1;
            sp_in = 63;
            sp_ld =1'b1;
        end

        fetch1: begin
            pc_ld = 0;
            mem_we = 0;
            mem_addr = pc;
            pc_ld = 0;
            sp_ld = 0;
            pc_inc = 1;
            ir_in = {mem_in, {16{1'b0}}}; //ne valja
            ir_ld = 1;                    //ne valja
            state_next = decode;
        end

        fetch2: begin
            // u mem_in je drugi bajt
            
            ir_in = {ir[31:16], mem_in};
            pc_inc = 1;
            mem_addr = ir[26:24];
            mem_we = 1'b0;
            state_next = save;
        end

        decode: begin

            //u mem_in je prvi bajt instrukcije
            ir_in = {mem_in, {16{1'b0}}}; 
            ir_ld = 1;        
            mem_we = 1'b0;            
            case (mem_in[15:12])
                MOV:
                    if(mem_in[3]) begin
                        mem_addr = pc;   
                        ir_ld = 1;
                        state_next = fetch2;
                    end
                else begin
                    mem_addr = mem_in[6:4];
                    state_next = load_b;
                end
                IN: begin
                    mem_addr = mem_in[10:8];                   
                    state_next = save;
                end

                OUT: begin
                    mem_addr = mem_in[10:8];                   
                    state_next = out_a_state;
                end

                ADD, SUB, MUL: begin   
                    mem_addr = mem_in[2:0];
                    state_next = load_c;
                end
                DIV: state_next= fetch1;
                STOP: begin
                    state_next = end_state;
                    if(mem_in[11:8]) begin //mozda bez 1000, zavisi
                        mem_addr = mem_in[10:8];
                        state_next = out_a_state;
                    end
                    else if(mem_in[7:4]) begin
                        mem_addr = mem_in[6:4];
                        state_next = out_b_state;
                    end
                    else if(mem_in[3:0]) begin
                        mem_addr = mem_in[2:0];
                        state_next = out_c_state;
                    end
                end
                    
            endcase
        end
        
        load_c: begin
            // u mem_in je c ili addr_c
            //mem_addr = IR.out[18:16];
            mem_we = 1'b0;
            if(!ir[19]) begin
            a_ld = 1'b1;   
            a_in = mem_in; // u acc se upisuje c
            mem_addr = ir[22:20];
            state_next = load_b;
            end
            else begin
                mem_addr = mem_in; 
                state_next = load_c_ind;
            end
        end

        load_c_ind: begin
            // u mem in je c
            //mem_addr = mem_in; 
            //mem_we = 1'b0;
            a_ld = 1'b1;   //mozda moze bez next-reg
            a_in = mem_in; //i tu je dobro valjda
            //if(IR.out[31])
            //state_next = out_c;
            //else
            mem_addr = ir[22:20];
            mem_we = 1'b0;
            state_next = load_b;
            end

        
        load_b: begin
            //u mem_in je podatak b ili addr b
            // u acc je c
            //mem_addr = IR.out[22:20];
            //mem_we = 1'b0;
            if(!ir[23]) begin
                a_ld = 1'b1;   //u acc ide alu rez ako nije stop
                alu_oc = ir[30:28] - 1;
                if(ir[31:28]) a_in = alu;
                else a_in = mem_in; 
                //mem_data = mem_in; //ovde isto dobro sad valjda
                mem_addr = ir[26:24];
                mem_we = 1'b0;
                state_next = save;
            end

            else begin
            mem_addr = ir[22:20];
            mem_we = 1'b0;
            state_next = load_b_ind;
            end
        end

        
        load_b_ind: begin
            // u mem_in je podatak b
            //mem_addr = IR.out[26:24]; 
            //mem_we = 1'b0;
            alu_oc = ir[30:28] - 1;
            a_ld = 1'b1;   //u acc ide alu rez
            a_in = alu;
            mem_data = mem_in;
            mem_addr = ir[26:24];
            mem_we = 1'b0;
            state_next = save;
            end





        save: begin
            //u mem_in je podatak a ili adresa od podatka a
            //u mem addr je realna addr a nije :((((
            //u memdata je b nijeeee :(((
            //u acc je alu ili b 
            state_next = fetch1;
            mem_addr = (ir[27]) ? mem_in : ir[26:24]; // sad je u mem_addr prava adresa a

            case (ir[31:28])
                MOV: begin 
                    mem_we = 1;
                    if(ir[19])
                        mem_data = ir[15:0];
                    else 
                        mem_data = a;
                end
                IN : begin
                    mem_data = in;
                    mem_we = 1;
                end
                OUT : out_next = mem_in;
                ADD, SUB, MUL : begin
                    mem_data = a;
                    mem_we = 1;
                end
                STOP : begin
                    state_next = end_state;
                    if(ir[27:24])
                    out_next = mem_in;
                    if(ir[23:20])
                    state_next = out_b_state;
                    else
                    if(ir[19:16])
                    state_next = out_c_state;
                end
                
            endcase
            
        end

        out_a_state: begin     
            if(ir[27]) begin        //load a ind
                mem_addr = ir[26:24]; 
                mem_we = 1'b0;
                state_next = out_a_ind;
            end
            else begin
                out_next = mem_in;
                state_next = fetch1;
                if(ir[31:18] == STOP)begin
                state_next = end_state;
                if(ir[19:16]) begin 
                    state_next = out_c_state;
                    mem_addr = ir[18:16];
                end
                if(ir[23:20]) begin 
                    state_next = out_b_state;
                    mem_addr = ir[22:20];
                end
            end
            end
        end

        out_a_ind: begin
            out_next = mem_in; 
            state_next = fetch1;
            if(ir[31:18] == STOP)begin
                state_next = end_state;
                if(ir[19:16]) begin 
                    state_next = out_c_state;
                    mem_addr = ir[18:16];
                end
                if(ir[23:20]) begin 
                    state_next = out_b_state;
                    mem_addr = ir[22:20];
                end
            end
            end


        
        out_b_state: begin
            mem_we = 1'b0;
            if(ir[23]) begin        
                mem_addr = ir[22:20]; 
                state_next = out_b_ind;
            end
            else begin
                out_next = mem_in;
                state_next = end_state;
                if(ir[19:16]) begin 
                    state_next = out_c_state;
                    mem_addr = ir[18:16];
                end
            end
        end


        out_b_ind: begin
            mem_we = 1'b0;
            out_next = mem_in;
            state_next = end_state;
            if(ir[19:16]) begin 
                state_next = out_c_state;
                mem_addr = ir[18:16];
            end
        end

        out_c_state: begin
            mem_we = 1'b0;
            if(ir[19]) begin        
                mem_addr = ir[18:16]; 
                state_next = out_c_ind;
            end
            else begin
                out_next = mem_in;
                state_next = end_state;
            end
        end

        out_c_ind: begin
            mem_we = 1'b0;
            out_next = mem_in;
            state_next = end_state;
        end

        end_state: state_next = end_state;
    endcase

end
    
endmodule
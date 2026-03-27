module top;

    reg [3:0]  dut_a;
    reg [3:0] dut_b;
    reg [2:0] dut_oc;
    wire [3:0] dut_f;

    reg dut_clk;
    reg dut_rst_n;
    reg dut_cl;
    reg dut_ld;
    reg dut_inc;
    reg dut_dec;
    reg dut_sr;
    reg dut_ir;
    reg dut_sl;
    reg dut_il;
    reg [3:0] dut_in;
    wire [3:0] dut_out;

    alu dut_alu(
        .a(dut_a),
        .b(dut_b),
        .oc(dut_oc),
        .f(dut_f)
    );

    register dut_register(
        .clk(dut_clk),
        .rst_n(dut_rst_n),
        .cl(dut_cl),
        .ld(dut_ld),
        .inc(dut_inc),
        .dec(dut_dec),
        .sr(dut_sr),
        .ir(dut_ir),
        .sl(dut_sl),
        .il(dut_il),
        .in(dut_in),
        .out(dut_out)
    );
    
    integer i;

    initial begin
        dut_rst_n = 1'b0;
        dut_clk = 1'b0;
        forever 
            #5 dut_clk = ~dut_clk;
    end

    initial begin
        $monitor(
            "time = %4d, a = %b, b = %b, oc = %b f = %b",
            $time, dut_a, dut_b, dut_oc, dut_f);  
    end

    always @(dut_out) begin
          $strobe("time = %4d, cl = %b, ld = %b, inc = %b, dec = %b, sr = %b, ir = %b, sl = %b, il = %b, in = %b, out = %b",
          $time, dut_cl, dut_ld, dut_inc, dut_dec, dut_sr, dut_ir, dut_sl, dut_il, dut_in, dut_out); 
       end

    initial begin
        for (i = 0; i < 2**10; i = i + 1) begin
            {dut_a, dut_b, dut_oc}  = i;
            #5;
        end
        $stop;

        {dut_cl, dut_ld, dut_inc, dut_dec, dut_sr, dut_ir, dut_sl, dut_il, dut_in} = {12{1'b0}};
        #7 dut_rst_n = 1'b1;
        repeat (1000) begin
            {dut_cl, dut_ld, dut_inc, dut_dec, dut_sr, dut_ir, dut_sl, dut_il, dut_in} = {$random} % (2**12);
            #10;
        end
        $finish;

    
    end

endmodule
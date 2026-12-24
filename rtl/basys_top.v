`timescale 1ns/1ps
module basys_top #(parameter DEBOUNCE=500000)(
 input clk,btnC,btnU, input [4:0] sw, output [15:0] led,
 output reg [6:0] seg, output [3:0] an, output dp);
 reg div2=0;
 always @(posedge clk) div2<=~div2;
 wire c;
`ifdef SYNTHESIS
 BUFG core_buf(.I(div2),.O(c));
`else
 assign c=div2;
`endif
 // Start once per stable press. Synchronize board inputs to the core.
 (* ASYNC_REG="TRUE" *) reg [6:0] meta=0,sync=0;
 always @(posedge c) begin meta<={btnU,btnC,sw}; sync<=meta; end
 reg [3:0] startup=0;
 always @(posedge c) startup<={startup[2:0],1'b1};
 wire reset=sync[6] || !startup[3];
 reg pressed;
 reg [19:0] stable;
 wire fire=(stable==DEBOUNCE-1)&&sync[5]&&!pressed;
 always @(posedge c) begin
   if(reset) begin pressed<=0;stable<=0;end
   else if(sync[5]==pressed) stable<=0;
   else if(stable==DEBOUNCE-1) begin pressed<=sync[5];stable<=0;end
   else stable<=stable+1;
 end

 // Synchronous ROM. Look ahead by one address on accepted pixels.
 (* rom_style="block" *) reg [7:0] images[0:12543];
 (* rom_style="block" *) reg [79:0] dense[0:1351];
 initial begin
   $readmemh("images.mem",images);
   $readmemh("dense.mem",dense);
 end
 localparam IDLE=0,PREP=1,START=2,RUN=3,DRAIN=4,SCAN=5;
 reg [2:0] state;
 reg [4:0] selection;
 reg [13:0] ptr;
 reg [7:0] pixel;
 wire ready,valid,done;
 wire signed [31:0] feature;
 wire take=(state==RUN)&&ready;
 wire [13:0] nextptr=(take && ptr<12543)?ptr+14'd1:ptr;
 always @(posedge c) pixel<=images[nextptr];
 // Keep the line buffers in reset between frames.
 reg core_enable=0;
 always @(posedge c) core_enable<=!reset && (state==PREP || state==START || (state==RUN && !done));
 cnn_TOP core(.clk(c),.rst_n(core_enable),
    .start(state==START),.done(done),.pixel_data(selection[4]?8'd0:pixel),
    .axis_ready(ready),.output_valid(valid),.result(feature));

 // The final valid and done coincide. Finish the registered ROM read
 // and accumulation before comparing the ten signed scores.
 reg [10:0] index;
 reg [79:0] weights;
 reg signed [11:0] value;
 reg pending;
 reg signed [31:0] score[0:9];
 reg [3:0] best,scan;
 reg signed [31:0] maximum;
 reg finished;
 always @(posedge c) if(valid) weights<=dense[index];
 integer j;
 always @(posedge c) begin
   if(reset) begin
     state<=IDLE;selection<=0;finished<=0;best<=0;ptr<=0;
     index<=0;pending<=0;scan<=0;maximum<=0;
     for(j=0;j<10;j=j+1) score[j]<=0;
   end else begin
     pending<=valid;
     if(valid) begin value<=feature[11:0];index<=index+1;end
     if(pending)
       for(j=0;j<10;j=j+1)
         score[j]<=score[j]+value*$signed(weights[j*8+:8]);
     case(state)
       IDLE: if(fire) begin
         selection<=sync[4:0];finished<=0;index<=0;state<=PREP;
         ptr<=sync[3:0]*14'd784;
         for(j=0;j<10;j=j+1) score[j]<=0;
       end
       PREP: state<=START;
       START: state<=RUN;
       RUN: begin ptr<=nextptr;if(done) state<=DRAIN;end
       DRAIN: begin maximum<=32'sh80000000;best<=0;scan<=0;state<=SCAN;end
       SCAN: begin
         if(score[scan]>maximum) begin maximum<=score[scan];best<=scan;end
         if(scan==9) begin finished<=1;state<=IDLE;end
         else scan<=scan+1;
       end
       default: state<=IDLE;
     endcase
   end
 end
 assign led={finished,state!=IDLE,selection[4],1'b0,selection[3:0],4'b0,best};
 assign an=4'b1110;
 assign dp=1;
 always @* begin
   if(!finished) seg=7'b0111111;
   else case(best)
     0:seg=7'h40;1:seg=7'h79;2:seg=7'h24;3:seg=7'h30;4:seg=7'h19;
     5:seg=7'h12;6:seg=7'h02;7:seg=7'h78;8:seg=7'h00;9:seg=7'h10;
     default:seg=7'h7f;
   endcase
 end
endmodule

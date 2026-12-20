`timescale 1ns / 1ps
////////////////////////////////////////////////////////
19 dec 2026
module quality : average
sleep hours: 2 am to 7:40 am then 8:30 am to 11 am

Get up at 11 am, laid on bed for more than hour.
Scrolled insta for more than hour. 
Cooked breakfast at 12 pm, took a breakfast at 12:20 pm.
Sat for while, scrolled insta and time passed here and there. Went to terrace for 20 mins.
Mom came from job, I laid on bed for 30 mins.
Dad came from job, 
me mom nd dad went to jewellery shop changed payal for for sima's srimant.
Did packing for going medhasan for almost 2 hours. for vyavhar and all.
Left ahemdadbad at 6 pm.
REached medhasan at 7:30 pm.
Took a dinner at 8:30 pm.
Badhane Kutumb vada ne bolavya, payal and kapda batavava mate.
badha betha for almost more than hour.
bhai came from modasa. used mobile for while.
went to bed at 12:30 am.

sleep hours: 12:30 am to 9 am
quality: below average
Get up at 9 am, sat for while, get ready at 10 am. Took a breakfast at 10:40 am. 
Did a jordar mathakut bcoz of bhutdi, they were saying ki payal amne naa batavi, to pachi papa bhi bagadya ane jordar gusso kari nakhyo.
peli bhutdi ne papa jordar bolya, pela mota ne pan bolya to hoon pn bolto hato. mathakut chali around hour.
pachi hoon, papa, kanti kaka, jitu kaka, dhyar kaka, went to sardoi.
sardoi na manso chokdi pr ubha hata, pachi almost 2 kalak tya j rahyo. sima na srimant ma javanu hatu etle.
pan fua khetar ma jata rhya etle, emne natu aavu etla mate. Fadiya na ane badha saga vada emne manava mte gaya pn fua naa manya. pachi mathur vevai fua ne 
page lagya to pn fua na manaya etle hoon emotional thai gayo, etle me vadhare gusso thai gayo, ane khasu badhu fua ne boli gayo gussa ma. 

pachi davli gaya at 2 pm.
vevar ma betha ane badhane madya.
took a lunch at 3:30 pm.
pachi tya besi rhyo till 5:30 pm.



module dram_dut(
    input reset_n,          // Active Low 
    input clock,            // Clock Input is 100MHz to 400MHz     
    input [7:0] data_in,
    input [7:0] col_addr,   // col_addr[0] and col_addr[1] must be 0x00 for Read/Write for BURST of 4 
    input [1:0] row_addr,
    input [1:0] bank_sel,
    input act_cmd,
    input pre_cmd,
    
    input ref_cmd,
    input read_cmd,
    input write_cmd,
    //inout dqs_inout,   	     // active high 
    input dqs_in,
    output dqs_out,
    input data_mask,  // not used in dut 
    output reg [7:0] data_out
    );

//reg [7:0] data_out; // commented this because it showed error

enum int unsigned { IDLE=0, ACTIVATE=1, WRITE=3,  READ=4, PRECHARGE=5, REFRESH=6, WR_DATA=7, RD_DATA=8, ACTOPRE=9, ERROR=10 } state, next_state;

reg  state_error_flag ;
reg  timing_error_flag;  

reg act_c,rd_c,wr_c,pre_c,ref_c;
reg [1:0]  rowAdr;  // changed it from 2:0 to 1:0
reg [7:0]  colAdr; 
reg [7:0]  data_reg[16]; 
reg [7:0]  datareg; 
reg [1:0]  bankSel; 
reg [1:0]  a1a0; 

// Delay in Cycles  (all are min timing unless define as max)

int  tact_to_rdwract = 2;  // not used in dut 
int  trd_to_rddata   = 4;
int  twr_to_wrdata   = 4;
int  trdwr_to_rdwr   = 10;  // not used in dut
int  trdwe_to_pre    = 10;
int tpre_to_refact   = 16;  // not used in dut
int tref_to_act      = 64;
int tref_to_ref_max  = 2048;  // not used in dut   
int burst_count      = 4; 

int delay_count     = 0;  // reg delay_count wasn't working
reg write_operation = 0;
reg read_operation  = 0; 

reg [3:0]bankactive;

// Control State Machine 

always@(*) begin: next_state_logic  // always_comb results in error because delay_count and a1a0 are assigned value at other place too

    next_state = IDLE; // default
   
    if($onehot0({act_cmd,write_cmd,read_cmd,pre_cmd,ref_cmd})) begin
        case(state) 
        IDLE:   begin 
                bankactive  = 4'b0000; // All bank inactive 
                state_error_flag = 0; 
                write_operation = 0;
                read_operation = 0; 
                if(act_cmd) begin 
                    next_state = ACTIVATE; 
                    bankactive[bank_sel] = 1'b1;     
                end 
                else if(ref_cmd) begin next_state = REFRESH; delay_count = tref_to_act; end  
                else if (!read_cmd | !write_cmd | !pre_cmd) next_state = state;  
                else begin next_state = ERROR; state_error_flag = 1;  
                    $display("ERROR:  READ,WRITE,PRECHARGE not valid  in IDLE STATE");
                end
                end
         
        ACTIVATE: begin 
                
                if(read_cmd) begin  next_state = READ; delay_count =  trd_to_rddata; end
                else if(write_cmd) begin next_state = WRITE; delay_count = twr_to_wrdata; end
                else if(pre_cmd) begin next_state = ACTOPRE ; delay_count = trdwe_to_pre ; end 
                else if(!act_cmd | !ref_cmd) next_state = state;
                else begin  next_state = ERROR; state_error_flag = 1;
                     $display("ERROR:  ACT_CMD or REF_CMD not valid  in ACTIVE STATE");
                end
        end
               
        WRITE: begin   
               if(bankactive[bank_sel] != 1)begin
                    next_state  = ERROR; 
                    state_error_flag = 1; 
                    $display("ERROR:  Bank bank_sel not active for WRITE"); 
               end 
               else if(delay_count == 0) begin 
                        next_state = WR_DATA; 
                        delay_count = burst_count;
                        write_operation = 1'b1; 
                        a1a0 = 0;
                end
                else next_state = state; 
                         
          end
          WR_DATA: begin
                if(delay_count == 0) begin 
                    next_state = ACTIVATE;  
                    write_operation = 1'b0; 
                end
                else next_state = state; 
          
          end
         
          READ: begin   
               if(bankactive[bank_sel] != 1)begin
                    next_state  = ERROR; 
                    state_error_flag = 1; 
                    $display("ERROR:  Bank bank_sel not active for READ"); 
               end 
               else if(delay_count == 0) begin 
                        next_state=RD_DATA; 
                        delay_count= burst_count;
                        read_operation = 1'b1; 
                        a1a0 = 0;
                end
                else next_state = state; 
                         
          end
          RD_DATA: begin
                if(delay_count == 0) begin 
                    next_state = ACTIVATE;  
                    read_operation = 1'b0; 
                    
                end
                else next_state = state; 
          
          end 
          // Following is RdWR or ACT to PRE delay 
          ACTOPRE:  begin
                if(delay_count == 0)begin
                    next_state = PRECHARGE; 
                    bankactive  = 4'b0000; // All bank inactive 
                end else 
                begin
                    next_state = state; 
                end
          
          end
          PRECHARGE: begin 
                next_state = IDLE ;   
          end 
          
          REFRESH: begin 
                if(delay_count == 0) begin 
                    next_state = IDLE;
                end else next_state = state; 
          end 
          ERROR: begin  
                $display("ERROR:  Test Env. Fails to generate proper sequence in proper time");
                $display("MODLE is Returing to IDLE state for next sequence DUE to ERROR");
                next_state = IDLE;  
          end
          default: next_state <= state;  
                
        endcase 
    end else begin
        next_state = ERROR; 
        state_error_flag = 1;
        $display("ERROR: Multiple Commands active in single clock Cycle");
    end

end: next_state_logic 

always @(posedge clock or negedge reset_n)
begin
    if(!reset_n) state <= IDLE;
    else begin
        state <= next_state; 
    end
end 

always @(posedge clock or negedge reset_n)
begin
 if(!reset_n) delay_count <= 0;
 else begin
    if(delay_count > 0) delay_count <= delay_count -1; 
 end
 
end

always @(posedge clock or negedge reset_n)
begin
 if(!reset_n) a1a0 <= 0;
 else begin
    if (read_operation | write_operation)  a1a0 <= a1a0 + 1; 
 end
 
end



assign dqs_out = (read_operation) ? clock : 1'b0;

//assign dqs_inout = (read_operation) ? dqs_inout : 8'bz;  // spelling error because there's no variable named "dqs_input"
//assign dqs_inout = (write_operation) ? clock : 1'b0 ;     // commented and excluded the inout type data strobe because it wasn't giving proper values in waveforms

always @(posedge clock or negedge reset_n) begin
    if(!reset_n) begin
        act_c <= 1'b0;
        pre_c <= 1'b0;
        ref_c <= 1'b0;
        rd_c  <= 1'b0;
        wr_c  <= 1'b0;
    
        rowAdr  <= 'h0;
        bankSel <= 'h0; 
        colAdr  <= 'h0;
        
    end else begin 
       
        act_c <= act_cmd;
        pre_c <= pre_cmd;
        ref_c <= ref_cmd;
        rd_c  <= read_cmd;
        wr_c  <= write_cmd;
       
        rowAdr       <= (act_cmd) ? row_addr : rowAdr ;
        bankSel      <= (act_cmd) ? bank_sel : bankSel ;
        colAdr[7:2]  <= (read_cmd | write_cmd) ? col_addr[7:2]: colAdr[7:2]; 
        colAdr[1:0]  <= a1a0;  
        //if(act_cmd) bankactive[bank_sel] <= 1'b1;  // commented because it was being repeated
    end  
      
end

    
// Control block state machine


// Memory Block addrss map 
// Size : 256 from top level ( c0 and c1 is used but with local logic) 
//                 ( c2 to c7 = 6bits used for (256 address) 
// generate with 4 bank * 4 Row = 16 device)


wire r0_bk0_sel = (rowAdr == 'b00) && (bankSel == 'b00);
wire r1_bk0_sel = (rowAdr == 'b01) && (bankSel == 'b00);
wire r2_bk0_sel = (rowAdr == 'b10) && (bankSel == 'b00);
wire r3_bk0_sel = (rowAdr == 'b11) && (bankSel == 'b00);
wire r0_bk1_sel = (rowAdr == 'b00) && (bankSel == 'b01);
wire r1_bk1_sel = (rowAdr == 'b01) && (bankSel == 'b01);
wire r2_bk1_sel = (rowAdr == 'b10) && (bankSel == 'b01);
wire r3_bk1_sel = (rowAdr == 'b11) && (bankSel == 'b01);
wire r0_bk2_sel = (rowAdr == 'b00) && (bankSel == 'b10);
wire r1_bk2_sel = (rowAdr == 'b01) && (bankSel == 'b10);
wire r2_bk2_sel = (rowAdr == 'b10) && (bankSel == 'b10);
wire r3_bk2_sel = (rowAdr == 'b11) && (bankSel == 'b10);
wire r0_bk3_sel = (rowAdr == 'b00) && (bankSel == 'b11);
wire r1_bk3_sel = (rowAdr == 'b01) && (bankSel == 'b11);
wire r2_bk3_sel = (rowAdr == 'b10) && (bankSel == 'b11);
wire r3_bk3_sel = (rowAdr == 'b11) && (bankSel == 'b11);


assign data_out =   (r0_bk0_sel) ? data_reg[0]:
                    (r1_bk0_sel) ? data_reg[1]:
                    (r2_bk0_sel) ? data_reg[2]:
                    (r3_bk0_sel) ? data_reg[3]:
                    (r0_bk1_sel) ? data_reg[4]:
                    (r1_bk1_sel) ? data_reg[5]:
                    (r2_bk1_sel) ? data_reg[6]:
                    (r3_bk1_sel) ? data_reg[7]:
                    (r0_bk2_sel) ? data_reg[8]:
                    (r1_bk2_sel) ? data_reg[9]:
                    (r2_bk2_sel) ? data_reg[10]:
                    (r3_bk2_sel) ? data_reg[11]:
                    (r0_bk3_sel) ? data_reg[12]:
                    (r1_bk3_sel) ? data_reg[13]:
                    (r2_bk3_sel) ? data_reg[14]:
                    (r3_bk3_sel) ? data_reg[15]: 8'bz;

Mem256x32  Mem_U0(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r0_bk0_sel),     
    .data_out(data_reg[0]) 
    );
 
Mem256x32  Mem_U1(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r1_bk0_sel),     
    .data_out(data_reg[1]) 
    );

Mem256x32  Mem_U2(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r2_bk0_sel),     
    .data_out(data_reg[2]) 
    ); 

Mem256x32  Mem_U3(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r3_bk0_sel),     
    .data_out(data_reg[3]) 
    ); 
  
  Mem256x32  Mem_U4(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r0_bk1_sel),     
    .data_out(data_reg[4]) 
    );
 
Mem256x32  Mem_U5(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r1_bk1_sel),     
    .data_out(data_reg[5]) 
    );

Mem256x32  Mem_U6(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r2_bk1_sel),     
    .data_out(data_reg[6]) 
    ); 

Mem256x32  Mem_U7(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r3_bk1_sel),     
    .data_out(data_reg[7]) 
    ); 
Mem256x32  Mem_U8(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r0_bk2_sel),     
    .data_out(data_reg[8]) 
    );
 
Mem256x32  Mem_U9(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r1_bk2_sel),     
    .data_out(data_reg[9]) 
    );

Mem256x32  Mem_U10(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r2_bk2_sel),     
    .data_out(data_reg[10]) 
    ); 

Mem256x32  Mem_U11(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r3_bk2_sel),     
    .data_out(data_reg[11]) 
    ); 
  
  Mem256x32  Mem_U12(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r0_bk3_sel),     
    .data_out(data_reg[12]) 
    );
 
Mem256x32  Mem_U13(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r1_bk3_sel),     
    .data_out(data_reg[13]) 
    );

Mem256x32  Mem_U14(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r2_bk3_sel),     
    .data_out(data_reg[14]) 
    ); 

Mem256x32  Mem_U15(
    .reset_n(reset_n),
    .clock(clock),
    .data_in(data_in),
    .wr_op(write_operation),
    .rd_op(read_operation),
    .address(colAdr),
    .dev_select(r3_bk3_sel),     
    .data_out(data_reg[15]) 
    );   
  
    
// ######################  PENDING TASK  ####################################
    
// To BE DONE BY Verification TEAM  
// Timing Check and ERROR Logic using c using assertion at latter stage 
    
// ######################  PENDING TASK  ####################################    
    
    
endmodule

module Mem256x32(
    input reset_n,
    input clock,
    input [7:0] data_in,
    input wr_op,
    input rd_op,
    input dev_select, 
    input [7:0] address,
    output reg [7:0] data_out
    );

//reg [7:0] data_out; // commented because it was giving error
reg [7:0] memory[0:256];  // 6bit address

always @(posedge clock or negedge reset_n) begin
    if(!reset_n) begin
       data_out <= 8'h00; 
    end else begin
        if(wr_op & dev_select) begin
            `ifdef DEBUG_MEM
            $display("Write Data %d at Mem Address= %d", data_in,address);     
            `endif 
            memory[address] <= data_in;
        end else if(rd_op & dev_select)begin
            `ifdef DEBUG_MEM
            $display("Read Data %d at Mem Address= %d", data_in,address);     
            `endif 
            data_out <= memory[address];
        end
    end
end
    
endmodule

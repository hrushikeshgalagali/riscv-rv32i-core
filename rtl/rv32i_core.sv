// Educational single-cycle RV32I implementation with a zero-latency memory interface.
module rv32i_core(
    input logic clk, reset,
    output logic [31:0] imem_addr,
    input logic [31:0] imem_rdata,
    output logic [31:0] dmem_addr, dmem_wdata,
    output logic [3:0] dmem_wstrb,
    output logic dmem_read,
    input logic [31:0] dmem_rdata,
    output logic halted,
    output logic [3:0] trap_cause,
    output logic retired
);
    logic [31:0] pc, regs[0:31];
    logic [31:0] pc_next, result, a, b, addr, shifted;
    logic [31:0] imm_i, imm_s, imm_b, imm_u, imm_j;
    logic write_rd, fault, branch_taken;
    logic [3:0] cause;
    wire [6:0] opcode=imem_rdata[6:0];
    wire [4:0] rd=imem_rdata[11:7], rs1=imem_rdata[19:15], rs2=imem_rdata[24:20];
    wire [2:0] funct3=imem_rdata[14:12];
    wire [6:0] funct7=imem_rdata[31:25];
    assign imem_addr=pc;

    always @* begin
        a=rs1==0?32'b0:regs[rs1];
        b=rs2==0?32'b0:regs[rs2];
        imm_i={{20{imem_rdata[31]}},imem_rdata[31:20]};
        imm_s={{20{imem_rdata[31]}},imem_rdata[31:25],imem_rdata[11:7]};
        imm_b={{19{imem_rdata[31]}},imem_rdata[31],imem_rdata[7],imem_rdata[30:25],imem_rdata[11:8],1'b0};
        imm_j={{11{imem_rdata[31]}},imem_rdata[31],imem_rdata[19:12],imem_rdata[20],imem_rdata[30:21],1'b0};
        imm_u={imem_rdata[31:12],12'b0};
        pc_next=pc+4;result=0;write_rd=0;fault=0;cause=2;branch_taken=0;
        dmem_addr=0;dmem_wdata=0;dmem_wstrb=0;dmem_read=0;addr=0;shifted=0;
        if(pc[1:0]!=0)begin fault=1;cause=0;end
        else case(opcode)
          7'h37: begin result=imm_u;write_rd=1;end // LUI
          7'h17: begin result=pc+imm_u;write_rd=1;end // AUIPC
          7'h6f: begin result=pc+4;write_rd=1;pc_next=pc+imm_j;
            if(pc_next[1:0]!=0)begin fault=1;cause=0;end
          end
          7'h67: begin
            if(funct3!=0)fault=1;
            else begin result=pc+4;write_rd=1;pc_next=(a+imm_i)&32'hfffffffe;
              if(pc_next[1:0]!=0)begin fault=1;cause=0;end
            end
          end
          7'h63: begin
            case(funct3)
              0:branch_taken=a==b; 1:branch_taken=a!=b;
              4:branch_taken=$signed(a)<$signed(b); 5:branch_taken=$signed(a)>=$signed(b);
              6:branch_taken=a<b; 7:branch_taken=a>=b;
              default:fault=1;
            endcase
            if(branch_taken)begin pc_next=pc+imm_b;if(pc_next[1:0]!=0)begin fault=1;cause=0;end end
          end
          7'h03: begin // loads
            addr=a+imm_i;dmem_addr={addr[31:2],2'b0};
            shifted=dmem_rdata>>(8*addr[1:0]);write_rd=1;dmem_read=1;
            case(funct3)
              0:result={{24{shifted[7]}},shifted[7:0]};
              1:begin result={{16{shifted[15]}},shifted[15:0]};if(addr[0])begin fault=1;cause=4;end end
              2:begin result=dmem_rdata;if(addr[1:0]!=0)begin fault=1;cause=4;end end
              4:result={24'b0,shifted[7:0]};
              5:begin result={16'b0,shifted[15:0]};if(addr[0])begin fault=1;cause=4;end end
              default:fault=1;
            endcase
          end
          7'h23: begin // stores
            addr=a+imm_s;dmem_addr={addr[31:2],2'b0};
            dmem_wdata=b<<(8*addr[1:0]);
            case(funct3)
              0:dmem_wstrb=4'b0001<<addr[1:0];
              1:begin dmem_wstrb=4'b0011<<addr[1:0];if(addr[0])begin fault=1;cause=6;end end
              2:begin dmem_wstrb=4'b1111;if(addr[1:0]!=0)begin fault=1;cause=6;end end
              default:fault=1;
            endcase
          end
          7'h13: begin // immediate arithmetic
            write_rd=1;
            case(funct3)
              0:result=a+imm_i; 2:result={31'b0,$signed(a)<$signed(imm_i)};
              3:result={31'b0,a<imm_i};4:result=a^imm_i;6:result=a|imm_i;7:result=a&imm_i;
              1:begin result=a<<rs2;if(funct7!=0)fault=1;end
              5:begin
                if(funct7==0)result=a>>rs2;
                else if(funct7==7'h20)result=$signed(a)>>>rs2;
                else fault=1;
              end
              default:fault=1;
            endcase
          end
          7'h33: begin // register arithmetic, reject M extension and illegal funct7
            write_rd=1;
            if(funct7!=0 && !(funct7==7'h20 && (funct3==0||funct3==5)))fault=1;
            else case(funct3)
              0:result=funct7 == 7'h20 ? a-b : a+b;1:result=a<<b[4:0];
              2:result={31'b0,$signed(a)<$signed(b)};3:result={31'b0,a<b};
              4:result=a^b;
              5:begin if(funct7==7'h20)result=$signed(a)>>>b[4:0];else result=a>>b[4:0];end
              6:result=a|b;7:result=a&b;
              default:fault=1;
            endcase
          end
          7'h0f: begin if(funct3!=0)fault=1;end // FENCE no-op under ordered memory model
          7'h73: begin
            fault=1;
            if(imem_rdata==32'h00100073)cause=3; // EBREAK
            else if(imem_rdata==32'h00000073)cause=11; // ECALL
          end
          default:fault=1;
        endcase
        if(fault||halted||reset)begin write_rd=0;dmem_wstrb=0;dmem_read=0;end
    end
    always_ff @(posedge clk) begin
      if(reset)begin
        pc<=0;halted<=0;trap_cause<=0;retired<=0;
        for(integer i=0;i<32;i=i+1)regs[i]<=0;
      end else begin
        retired<=0;
        if(!halted)begin
          if(fault)begin halted<=1;trap_cause<=cause;end
          else begin
            pc<=pc_next;
            if(write_rd&&rd!=0)regs[rd]<=result;
            retired<=1;
          end
        end
        regs[0]<=0;
      end
    end
endmodule

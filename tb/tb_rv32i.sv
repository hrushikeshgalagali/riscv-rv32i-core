`timescale 1ns/1ps
module tb_rv32i;
  logic clk=0, reset=1;
  always #5 clk=~clk;
  logic [31:0] imem_addr,imem_rdata,dmem_addr,dmem_wdata,dmem_rdata;
  logic [3:0] dmem_wstrb,trap_cause;
  logic dmem_read,halted,retired;
  logic [31:0] imem[0:4095], memory[0:255], signature[0:1023];
  string program_path, sig_path;
  int signed expected_count,cause,words,seen=0,cycles=0;
  rv32i_core dut(.*);
  always @* begin
    imem_rdata=imem_addr<16384?imem[imem_addr[13:2]]:32'hffffffff;
    dmem_rdata=dmem_addr<1024?memory[dmem_addr[9:2]]:0;
  end
  initial begin
    if(!$value$plusargs("program=%s",program_path)||!$value$plusargs("sig=%s",sig_path)
       ||!$value$plusargs("count=%d",expected_count)||!$value$plusargs("cause=%d",cause)
       ||!$value$plusargs("words=%d",words))$fatal(1,"missing plusargs");
    for(int k=0;k<4096;k++)imem[k]=32'hffffffff;
    for(int k=0;k<256;k++)memory[k]=0;
    $readmemh(program_path,imem,0,words-1);
    if(expected_count>0)$readmemh(sig_path,signature,0,expected_count-1);
    if(expected_count>0)begin $dumpfile("rv32i.vcd");$dumpvars(0,tb_rv32i);end
    repeat(3)@(negedge clk);reset=0;
  end
  always @(posedge clk)if(!reset)begin
    cycles<=cycles+1;
    if(dmem_wstrb!=0)begin
      if(dmem_addr==32'h100)begin
        if(seen>=expected_count||dmem_wstrb!==4'hf||dmem_wdata!==signature[seen])
          $fatal(1,"signature mismatch index %0d actual %h expected %h",seen,dmem_wdata,signature[seen]);
        seen<=seen+1;
      end else if(dmem_addr>=1024)$fatal(1,"store out of test memory");
      else for(int b=0;b<4;b++)if(dmem_wstrb[b])memory[dmem_addr[9:2]][b*8+:8]<=dmem_wdata[b*8+:8];
    end
    if(halted)begin
      if(seen!=expected_count || trap_cause!=4'(cause) || dmem_wstrb!=0 || dmem_read)
        $fatal(1,"halt mismatch seen=%0d expected=%0d cause=%0d expected=%0d",seen,expected_count,trap_cause,cause);
      $display("RV32I PASS %s signatures=%0d trap=%0d cycles=%0d",program_path,seen,trap_cause,cycles);
      $finish;
    end
    if(cycles>10000)$fatal(1,"timeout");
  end
endmodule

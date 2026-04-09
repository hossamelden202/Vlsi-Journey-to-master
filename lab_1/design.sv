// This is the SystemVerilog interface that we will use to connect
// our design to our UVM testbench.
interface dut_if;
  logic clock, reset, enable;
  logic [3:0] q;
endinterface

`include "uvm_macros.svh"

// This is our design module.
// 
// It is an empty design that simply prints a message whenever
// the clock toggles.
module dut_async_reset(dut_if dif);
  import uvm_pkg::*;
  always @(posedge dif.clock or posedge dif.reset)
    if(dif.reset == 1) begin
    	dif.q <= 4'b1111;
    end
  else if(dif.enable == 1) begin
      dif.q <= {dif.q[2:0], ~dif.q[3]};
  end
  else
  begin
      dif.q <= dif.q;
  end
endmodule

// DUT #2: The new one with SYNCHRONOUS reset
module dut_sync_reset(dut_if dif);
  // Note the sensitivity list only contains the clock
  always @(posedge dif.clock)
    if(dif.reset == 1) begin
        dif.q <= 4'b1111;
    end
    else if(dif.enable == 1) begin
        dif.q <= {dif.q[2:0], ~dif.q[3]};
    end
endmodule

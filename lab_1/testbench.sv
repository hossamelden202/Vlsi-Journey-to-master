// testbench.sv
`include "uvm_macros.svh"

// The interface is defined once, used by both DUTs
// interface dut_if;
//   logic clock, reset, enable;
//   logic [3:0] q;
// endinterface

// The package is included AFTER the interface definition
`include "my_testbench_pkg.svh"

// DUT #1: The original with ASYNCHRONOUS reset
// module dut_async_reset(dut_if dif);
//   always @(posedge dif.clock or posedge dif.reset)
//     if(dif.reset == 1)
//         dif.q <= 4'b1111;
//     else if(dif.enable == 1)
//         dif.q <= {dif.q[2:0], ~dif.q[3]};
// endmodule

// // DUT #2: The new one with SYNCHRONOUS reset
// module dut_sync_reset(dut_if dif);
//   // Note the sensitivity list only contains the clock
//   always @(posedge dif.clock)
//     if(dif.reset == 1)
//         dif.q <= 4'b1111;
//     else if(dif.enable == 1)
//         dif.q <= {dif.q[2:0], ~dif.q[3]};
// endmodule


// The top module that starts the UVM test
module top;
  import uvm_pkg::*;
  import my_testbench_pkg::*;

  dut_if dut_if1();
  
  // Use a compiler directive to choose which DUT to instantiate
`ifdef SYNC_RESET_TEST
  dut_sync_reset dut1(.dif(dut_if1));
  initial $display("INFO: Instantiating DUT with Synchronous Reset.");
`else
  dut_async_reset dut1(.dif(dut_if1));
  initial $display("INFO: Instantiating DUT with Asynchronous Reset.");
`endif

  // Clock generator
  initial begin
    dut_if1.clock = 0;
    forever #5 dut_if1.clock = ~dut_if1.clock;
  end
  
  initial begin
    uvm_config_db#(virtual dut_if)::set(null, "*", "dut_vif", dut_if1);
    // An empty run_test() lets us choose the test from the command line
    run_test("synchronous_reset_test");
  end
  
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, top);
  end
endmodule
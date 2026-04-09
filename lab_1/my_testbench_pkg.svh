// my_testbench_pkg.svh
package my_testbench_pkg;
  import uvm_pkg::*;
  
  `include "my_sequence.svh"
  `include "my_driver.svh"
  
  // Agent and Environment classes remain unchanged
  class my_agent extends uvm_agent; `uvm_component_utils(my_agent) my_driver driver; uvm_sequencer#(my_transaction) sequencer; function new(string name, uvm_component parent); super.new(name, parent); endfunction function void build_phase(uvm_phase phase); driver = my_driver::type_id::create("driver", this); sequencer = uvm_sequencer#(my_transaction)::type_id::create("sequencer", this); endfunction function void connect_phase(uvm_phase phase); driver.seq_item_port.connect(sequencer.seq_item_export); endfunction task run_phase(uvm_phase phase); endtask endclass
  class my_env extends uvm_env; `uvm_component_utils(my_env) my_agent agent; function new(string name, uvm_component parent); super.new(name, parent); endfunction function void build_phase(uvm_phase phase); agent = my_agent::type_id::create("agent", this); endfunction endclass
  
  // A base test class to build the environment and get the interface
  class base_test extends uvm_test;
    `uvm_component_utils(base_test)
    
    my_env env;
    virtual dut_if dut_vif;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    
    function void build_phase(uvm_phase phase);
      env = my_env::type_id::create("env", this);
      if(!uvm_config_db#(virtual dut_if)::get(this, "", "dut_vif", dut_vif))
        `uvm_fatal("TEST", "uvm_config_db::get failed for dut_vif")
    endfunction
  endclass

  // Your original test, now inheriting from the base test
  class asynchronous_test extends base_test;
    `uvm_component_utils(asynchronous_test)
    
    function new(string name = "asynchronous_test", uvm_component parent=null);
      super.new(name, parent);
    endfunction

    // This is your proven test logic from before
    task run_phase(uvm_phase phase);
      logic [3:0] q_expected;
      phase.raise_objection(this);
      `uvm_info(get_type_name(), "Running Asynchronous Reset & Count Test...", UVM_LOW)
      
      fork // Check reset value
        begin
          wait (dut_vif.reset == 1);
          @(posedge dut_vif.clock);
          if (dut_vif.q == 4'b1111) `uvm_info("RESET_CHECK", "PASS: Reset value is 1111.", UVM_LOW)
          else `uvm_error("RESET_CHECK", $sformatf("FAIL: Expected 1111 on reset, got %b", dut_vif.q))
        end
      join_none

      wait (dut_vif.reset == 0);
      q_expected = 4'b1111; // First value after reset
      
      fork // Check counting sequence
        forever begin
          @(posedge dut_vif.clock);
          if (dut_vif.enable) begin
            if (dut_vif.q != q_expected) `uvm_error("COUNT_CHECK", $sformatf("FAIL: Expected %b, got %b", q_expected, dut_vif.q))
              else `uvm_info("COUNT_CHECK", $sformatf("PASS: got %b", dut_vif.q), UVM_LOW)
            q_expected = {q_expected[2:0], ~q_expected[3]};
          end
        end
      join_none
      
      #200;
      phase.drop_objection(this);
    endtask
  endclass

  // NEW TEST: Specifically for the synchronous reset DUT
  class synchronous_reset_test extends base_test;
    `uvm_component_utils(synchronous_reset_test)
    
    function new(string name = "synchronous_reset_test", uvm_component parent=null);
      super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      `uvm_info(get_type_name(), "Running Synchronous Reset Verification Test...", UVM_LOW)
      
      // 1. Let counter run so q is not the reset value
      wait (dut_vif.reset == 0);
      repeat(3) @(posedge dut_vif.clock);
      `uvm_info(get_type_name(), $sformatf("Counter value is %b. Asserting reset now.", dut_vif.q), UVM_MEDIUM)
      
      // 2. Assert reset BETWEEN clock edges (while clock is low)
      #2; 
      dut_vif.reset <= 1;
      
      // 3. Check that the output has NOT changed yet
      #1;
      if (dut_vif.q != 4'b1111) `uvm_info("SYNC_CHECK", "PASS: Output did not reset asynchronously.", UVM_LOW)
      else `uvm_error("SYNC_CHECK", "FAIL: Output reset without a clock edge!")
      
      // 4. Wait for the next rising clock edge
      @(posedge dut_vif.clock);
      #1
      // 5. Now, check that the output has reset
      if (dut_vif.q == 4'b1111) `uvm_info("SYNC_CHECK", "PASS: Output reset correctly on the clock edge.", UVM_LOW)
        else `uvm_error("SYNC_CHECK", $sformatf("FAIL: Output did not reset on the clock edge got %b!", dut_vif.q))
      
      phase.drop_objection(this);
    endtask
  endclass
endpackage
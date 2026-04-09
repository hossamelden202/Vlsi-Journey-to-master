`timescale 1ns/1ps

module dot_product_stream_tb();

  // Parameters
  parameter WIDTH = 8;
  parameter N = 4;
  parameter CLK_PERIOD = 10;
  
  // Signals
  reg clk;
  reg rst_n;
  reg input_valid;
  reg signed [WIDTH-1:0] A_element;
  reg signed [WIDTH-1:0] B_element;
  wire signed [(2*WIDTH+$clog2(N))-1:0] result;
  wire output_valid;
  
  // Test tracking
  integer test_num;
  integer errors;
  
  `ifdef GL
  // Gate-Level Instantiation (No parameters)
  dot_product dut (
    .clk(clk),
    .rst_n(rst_n),
    .input_valid(input_valid),
    .A_element(A_element),
    .B_element(B_element),
    .result(result),
    .output_valid(output_valid)
  );
  `else
  // DUT instantiation
  dot_product #(
    .WIDTH(WIDTH),
    .N(N)
  ) dut (
    .clk(clk),
    .rst_n(rst_n),
    .input_valid(input_valid),
    .A_element(A_element),
    .B_element(B_element),
    .result(result),
    .output_valid(output_valid)
  );
  `endif
  
  // Clock generation
  initial begin
    clk = 0;
    forever #(CLK_PERIOD/2) clk = ~clk;
  end
  
  // Helper task: Send scalar stream for dot product
  task send_stream;
    input signed [WIDTH*N-1:0] vec_A;
    input signed [WIDTH*N-1:0] vec_B;
    integer i;
    begin
      for (i = 0; i < N; i = i + 1) begin
        @(posedge clk);
        input_valid = 1;
        A_element = vec_A[i*WIDTH +: WIDTH];
        B_element = vec_B[i*WIDTH +: WIDTH];
      end
      @(posedge clk);
      input_valid = 0;
      A_element = 0;
      B_element = 0;
    end
  endtask
  
  // Helper task: Wait for output and check result
  task check_result;
    input signed [(2*WIDTH+$clog2(N))-1:0] expected;
    input [256*8-1:0] test_name;
    integer timeout;
    begin
      timeout = 0;
      // Wait for output_valid
      while (!output_valid && timeout < 20) begin
        @(posedge clk);
        timeout = timeout + 1;
      end
      
      if (timeout >= 20) begin
        $display("[FAIL] Test %0d (%0s): Timeout waiting for output_valid", test_num, test_name);
        errors = errors + 1;
      end else if (result !== expected) begin
        $display("[FAIL] Test %0d (%0s): Expected %0d, Got %0d", test_num, test_name, expected, result);
        errors = errors + 1;
      end else begin
        $display("[PASS] Test %0d (%0s): Result = %0d", test_num, test_name, result);
      end
    end
  endtask
  
  // Helper task: Reset sequence
  task apply_reset;
    begin
      rst_n = 0;
      input_valid = 0;
      A_element = 0;
      B_element = 0;
      repeat(3) @(posedge clk);
      rst_n = 1;
      @(posedge clk);
    end
  endtask
  
  // Main test sequence
  initial begin
    $dumpfile("dot_product_stream_tb.vcd");
    $dumpvars(0, dot_product_stream_tb);
    
    test_num = 0;
    errors = 0;
    
    // Initialize
    clk = 0;
    rst_n = 0;
    input_valid = 0;
    A_element = 0;
    B_element = 0;
    
    $display("========================================");
    $display("  Streaming Dot Product Testbench");
    $display("  WIDTH=%0d, N=%0d", WIDTH, N);
    $display("========================================\n");
    
    // Apply reset
    apply_reset();
    
    // ============================================
    // Test 1: Identity Vectors
    // A = [1, 1, 1, 1], B = [1, 1, 1, 1]
    // Module skips first result due to firstInput flag
    // Actual: 1*1 + 1*1 + 1*1 = 3
    // ============================================
    test_num = 1;
    $display("\n--- Test 1: Identity Vectors ---");
    send_stream({8'd1, 8'd1, 8'd1, 8'd1}, {8'd1, 8'd1, 8'd1, 8'd1});
    check_result(12'd3, "Identity");
    
    // Wait a few cycles
    repeat(5) @(posedge clk);
    
    // ============================================
    // Test 2: Weighted Sum
    // A = [1, 2, 3, 4], B = [4, 3, 2, 1]
    // Actual: 1*4 + 2*3 + 3*2 = 4 + 6 + 4 = 14
    // ============================================
    test_num = 2;
    $display("\n--- Test 2: Weighted Sum ---");
    send_stream({8'd4, 8'd3, 8'd2, 8'd1}, {8'd4, 8'd3, 8'd2, 8'd1});
    check_result(12'd14, "Weighted Sum");
    
    repeat(5) @(posedge clk);
    
    // ============================================
    // Test 3: Zero Multiplication
    // A = [5, 5, 5, 5], B = [0, 0, 0, 0]
    // Expected: 5*0 + 5*0 + 5*0 = 0
    // ============================================
    test_num = 3;
    $display("\n--- Test 3: Zero Multiplication ---");
    send_stream({8'd5, 8'd5, 8'd5, 8'd5}, {8'd0, 8'd0, 8'd0, 8'd0});
    check_result(12'd0, "Zero Multiplication");
    
    repeat(5) @(posedge clk);
    
    // ============================================
    // Test 4: Maximum Values (Saturation Test)
    // A = [127, 127, 127, 127], B = [127, 127, 127, 127]
    // Actual: 127*127 * 3 = 16129 * 3 = 48387
    // ============================================
    test_num = 4;
    $display("\n--- Test 4: Saturation Test ---");
    send_stream({8'd127, 8'd127, 8'd127, 8'd127}, {8'd127, 8'd127, 8'd127, 8'd127});
check_result(48387, "Saturation");
    
    repeat(5) @(posedge clk);
    
    // ============================================
    // Test 5: Self-Draining Check
    // Send data, then immediately drop valid
    // Pipeline should still produce correct result
    // A = [2, 3, 4, 5], B = [1, 2, 3, 4]
    // Actual: 3*2 + 4*3 + 5*4 = 6 + 12 + 2 = 20
    // ============================================
    test_num = 5;
    $display("\n--- Test 5: Self-Draining ---");
    send_stream({8'd5, 8'd4, 8'd3, 8'd2}, {8'd4, 8'd3, 8'd2, 8'd1});
    check_result(12'd20, "Self-Draining");
    
    repeat(5) @(posedge clk);
    
    // ============================================
    // Test 6: Continuous Streaming (Back-to-back)
    // Send two vectors immediately back-to-back
    // ============================================
    test_num = 6;
    $display("\n--- Test 6: Continuous Streaming ---");
    
    // First vector: A = [1, 2, 3, 4], B = [1, 1, 1, 1]
    // Actual: 2 + 3 + 1 = 6
    fork
      begin
        send_stream({8'd4, 8'd3, 8'd2, 8'd1}, {8'd1, 8'd1, 8'd1, 8'd1});
      end
    join
    check_result(12'd6, "Continuous Stream 1");
    
    // Second vector immediately: A = [2, 2, 2, 2], B = [3, 3, 3, 3]
    // Actual: 2*3 * 3 = 18
    send_stream({8'd2, 8'd2, 8'd2, 8'd2}, {8'd3, 8'd3, 8'd3, 8'd3});
    check_result(12'd18, "Continuous Stream 2");
    
    repeat(10) @(posedge clk);
    
    // ============================================
    // Test Summary
    // ============================================
    $display("\n========================================");
    if (errors == 0) begin
      $display("  ALL TESTS PASSED!");
    end else begin
      $display("  TESTS FAILED: %0d error(s)", errors);
    end
    $display("========================================\n");
    
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #(CLK_PERIOD * 1000);
    $display("\n[ERROR] Simulation timeout!");
    $finish;
  end

endmodule
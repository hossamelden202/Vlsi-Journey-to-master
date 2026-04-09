module dot_product #(
  parameter WIDTH = 8,
  parameter N = 4
)(
  input wire clk,
  input wire rst_n,
  
  input wire input_valid,
  
  input wire [(WIDTH)-1:0] A_element,
  input wire [(WIDTH)-1:0] B_element,
  
  output reg [(2*WIDTH+$clog2(N)) - 1 : 0] result = 0,
  output reg output_valid = 0
);

 reg[$clog2(N)-1:0] counter = $clog2(N)'(N - 1);
 reg[WIDTH-1:0] A_reg = 0;
 reg[WIDTH-1:0] B_reg = 0;
 reg[WIDTH-1:0] A_reg_2 = 0;
 reg[WIDTH-1:0] B_reg_2 = 0;
 
 reg[(2*WIDTH + $clog2(N)) - 1 : 0] mult_2 = 0;
 reg[(2*WIDTH + $clog2(N)) - 1 : 0] accu_2 = 0;
 
 reg firstInput = 1;
 reg computeEnable = 1;
 reg isComputing = 0;
 
 wire signed [WIDTH-1:0] A_wire;
 wire signed [WIDTH-1:0] B_wire;
 wire signed [(2*WIDTH + $clog2(N)) - 1 : 0] mult_w1;
 wire signed [(2*WIDTH + $clog2(N)) - 1 : 0] accu_w1;
 
 assign A_wire = A_reg_2;
 assign B_wire = B_reg_2;
 assign mult_w1 = A_wire * B_wire;
 assign accu_w1 = mult_2 + accu_2; 

 always @(posedge clk or negedge rst_n)
 begin
   
   if(!rst_n)
   begin
     counter <= $clog2(N)'(N - 1);
     A_reg <= 0;
     B_reg <= 0;
     A_reg_2 <= 0;
     B_reg_2 <= 0;
     result <= 0;
     output_valid <= 0;
     firstInput <= 1;
     computeEnable <= 1;
     isComputing <= 0;
   end
   else if(input_valid || (counter > 0 && computeEnable))
   begin
     mult_2 <= mult_w1;
     accu_2 <= accu_w1;
     A_reg_2 <= A_reg;
     B_reg_2 <= B_reg;
     output_valid <= 0;
     computeEnable <= 1;
     
     if(input_valid)
     begin
       A_reg <= A_element;
       B_reg <= B_element;
       isComputing <= 1;
     end
     else
     begin
       A_reg <= 0;
       B_reg <= 0;
     end
     
     if(counter == 0)
     begin
       accu_2 <= 0;
     end
     
     if(counter == $clog2(N)'(N - 1) && isComputing) begin
       counter <= 0;
       
       if(!firstInput)
       begin
          output_valid <= 1;
          result <= accu_w1;
       end
       else
       begin
         firstInput <= 0;
       end
     end else if(counter < $clog2(N)'(N - 1)) begin
       counter <= counter + 1;
     end
   end
   else
   begin
     output_valid <= 0;
     counter <= $clog2(N)'(N - 1);
     computeEnable <= 0;
     isComputing <= 0;
   end
 end

endmodule

   

\m4_TLV_version 1d: tl-x.org

\SV
   m4_makerchip_module

\TLV
   |calc
      @1
         // Reset signal
         $reset = *reset;

         // Single-bit counter
         $cnt = $reset ? 1'b0 : >>1$cnt + 1'b1;

         // Valid signal for alternate cycles
         $valid = $cnt;

         // Calculator inputs
         $val1[31:0] = >>2$out;
         $val2[31:0] = $rand2[3:0];

         // Operation selector
         $op[1:0] = $rand1[1:0];

         // Arithmetic operations
         $sum[31:0] = $val1 + $val2;
         $diff[31:0] = $val1 - $val2;
         $prod[31:0] = $val1 * $val2;
         $quot[31:0] = ($val2 != 0) ? $val1 / $val2 : 32'b0;

      @2
         // Output multiplexer
         $out[31:0] = ($reset || !$valid) ? 32'b0 :
                      ($op == 2'b00) ? $sum :
                      ($op == 2'b01) ? $diff :
                      ($op == 2'b10) ? $prod :
                                       $quot;

   // Simulation control
   *passed = *cyc_cnt > 40;
   *failed = 1'b0;

\SV
   endmodule

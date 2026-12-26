\m4_TLV_version 1d: tl-x.org
\SV
   // RISC-V MYTH Workshop
   // Complete Fetch, Decode, ALU, Register File and Branches

   m4_include_lib(['https://raw.githubusercontent.com/BalaDhinesh/RISC-V_MYTH_Workshop/master/tlv_lib/risc-v_shell_lib.tlv'])

\SV
   m4_makerchip_module

\TLV

   // =====================================
   // Sum 1 to 9 Program
   // =====================================

   m4_asm(ADD, r10, r0, r0)
   m4_asm(ADD, r14, r10, r0)
   m4_asm(ADDI, r12, r10, 1010)
   m4_asm(ADD, r13, r10, r0)

   // Loop
   m4_asm(ADD, r14, r13, r14)
   m4_asm(ADDI, r13, r13, 1)
   m4_asm(BLT, r13, r12, 1111111111000)
   m4_asm(ADD, r10, r14, r0)

   m4_define_hier(['M4_IMEM'], M4_NUM_INSTRS)

   |cpu
      @0
         // =====================================
         // Instruction Fetch and PC
         // =====================================

         $reset = *reset;

         // Program Counter with Branch Support
         $pc[31:0] =
            >>1$reset ? 32'b0 :
            >>1$taken_br ? >>1$br_tgt_pc :
            >>1$pc + 32'd4;

         // Instruction Memory Read Enable
         $imem_rd_en = !$reset;

         // Instruction Memory Address
         $imem_rd_addr[M4_IMEM_INDEX_CNT-1:0] =
            $pc[M4_IMEM_INDEX_CNT+1:2];

      @1
         // =====================================
         // Instruction Fetch
         // =====================================

         $instr[31:0] = $imem_rd_data[31:0];

         // =====================================
         // Instruction Type Decode
         // =====================================

         $is_i_instr =
            ($instr[6:2] ==? 5'b0000x) ||
            ($instr[6:2] ==? 5'b001x0) ||
            ($instr[6:2] ==? 5'b11001);

         $is_r_instr =
            ($instr[6:2] ==? 5'b01100) ||
            ($instr[6:2] ==? 5'b01011) ||
            ($instr[6:2] ==? 5'b01110) ||
            ($instr[6:2] ==? 5'b10100);

         $is_s_instr =
            ($instr[6:2] ==? 5'b0100x);

         $is_b_instr =
            ($instr[6:2] ==? 5'b11000);

         $is_u_instr =
            ($instr[6:2] ==? 5'b0x101);

         $is_j_instr =
            ($instr[6:2] ==? 5'b11011);

         // =====================================
         // Immediate Decode
         // =====================================

         $imm[31:0] =
            $is_i_instr ?
               {{21{$instr[31]}}, $instr[30:20]} :

            $is_s_instr ?
               {{21{$instr[31]}},
                $instr[30:25],
                $instr[11:7]} :

            $is_b_instr ?
               {{20{$instr[31]}},
                $instr[7],
                $instr[30:25],
                $instr[11:8],
                1'b0} :

            $is_u_instr ?
               {$instr[31:12], 12'b0} :

            $is_j_instr ?
               {{12{$instr[31]}},
                $instr[19:12],
                $instr[20],
                $instr[30:21],
                1'b0} :

               32'b0;

         // =====================================
         // Instruction Field Decode
         // =====================================

         $opcode[6:0] = $instr[6:0];

         $funct3[2:0] = $instr[14:12];

         $funct7[6:0] = $instr[31:25];

         // =====================================
         // Register Validity
         // =====================================

         $rs1_valid =
            $is_r_instr ||
            $is_i_instr ||
            $is_s_instr ||
            $is_b_instr;

         $rs2_valid =
            $is_r_instr ||
            $is_s_instr ||
            $is_b_instr;

         $rd_valid =
            $is_r_instr ||
            $is_i_instr ||
            $is_u_instr ||
            $is_j_instr;

         // =====================================
         // Register Field Decode
         // =====================================

         ?$rs1_valid
            $rs1[4:0] = $instr[19:15];

         ?$rs2_valid
            $rs2[4:0] = $instr[24:20];

         ?$rd_valid
            $rd[4:0] = $instr[11:7];

         // =====================================
         // Instruction Decode
         // =====================================

         $dec_bits[10:0] =
            {$funct7[5], $funct3, $opcode};

         // Arithmetic Instructions
         $is_add =
            $dec_bits ==? 11'b0_000_0110011;

         $is_addi =
            $dec_bits ==? 11'bx_000_0010011;

         // Branch Instructions
         $is_beq =
            $dec_bits ==? 11'bx_000_1100011;

         $is_bne =
            $dec_bits ==? 11'bx_001_1100011;

         $is_blt =
            $dec_bits ==? 11'bx_100_1100011;

         $is_bge =
            $dec_bits ==? 11'bx_101_1100011;

         $is_bltu =
            $dec_bits ==? 11'bx_110_1100011;

         $is_bgeu =
            $dec_bits ==? 11'bx_111_1100011;

         // =====================================
         // Register File Read
         // =====================================

         $rf_rd_en1 = $rs1_valid;
         $rf_rd_en2 = $rs2_valid;

         $rf_rd_index1[4:0] =
            $rs1_valid ? $rs1 : 5'b0;

         $rf_rd_index2[4:0] =
            $rs2_valid ? $rs2 : 5'b0;

         // =====================================
         // Register File Read Part 2
         // =====================================

         $src1_value[31:0] = $rf_rd_data1[31:0];

         $src2_value[31:0] = $rf_rd_data2[31:0];

         // =====================================
         // ALU Implementation
         // =====================================

         $result[31:0] =
            $is_addi ?
               ($src1_value + $imm) :

            $is_add ?
               ($src1_value + $src2_value) :

               32'b0;

         // =====================================
         // Register File Write
         // =====================================

         $rf_wr_en =
            $rd_valid &&
            ($rd != 5'b00000) &&
            ($is_add || $is_addi) &&
            !$reset;

         $rf_wr_index[4:0] =
            $rd_valid ? $rd : 5'b0;

         $rf_wr_data[31:0] = $result;

         // =====================================
         // Branch Implementation
         // =====================================

         // Branch Target PC
         $br_tgt_pc[31:0] = $pc + $imm;

         // Branch Decision
         // Signed comparisons corrected

         $taken_br =
            $is_beq ?
               ($src1_value == $src2_value) :

            $is_bne ?
               ($src1_value != $src2_value) :

            $is_blt ?
               (signed'($src1_value) <
                signed'($src2_value)) :

            $is_bge ?
               (signed'($src1_value) >=
                signed'($src2_value)) :

            $is_bltu ?
               ($src1_value < $src2_value) :

            $is_bgeu ?
               ($src1_value >= $src2_value) :

               1'b0;

   // =====================================
   // Simulation Control
   // =====================================

   *passed = *cyc_cnt > 40;
   *failed = 1'b0;

   // =====================================
   // Memory and Register File
   // =====================================

   |cpu
      m4+imem(@1)

      m4+rf(@1, @1)

      // Data Memory
      //m4+dmem(@4)

   // CPU Visualization
   m4+cpu_viz(@4)

\SV
   endmodule
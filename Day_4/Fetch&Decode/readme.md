# RV-D4SK2: Fetch and Decode

> **Day 4 | Basic RISC-V CPU Micro-architecture | RISC-V MYTH Workshop**

## Overview

This section documents the **seven Fetch and Decode labs (RV-D4SK2 L1–L7)**. We start by generating a program counter, connect instruction memory, recognize RISC-V instruction formats, construct immediate values, extract instruction fields, mark valid register fields, and finally identify individual instructions. The work uses **TL-Verilog in Makerchip**.

The images below are extracted from the supplied Day 4 reference document and are placed immediately beside their corresponding topics. This README links to local files, so GitHub displays them when the complete folder is uploaded.

## Learning Objectives

- Explain the PC and sequential instruction fetch.
- Connect the instruction-memory read interface.
- Distinguish R, I, S, B, U and J instruction encodings.
- Construct sign-extended immediates from discontiguous instruction bits.
- Decode `opcode`, `funct3`, `funct7`, `rs1`, `rs2`, and `rd`.
- Use TL-Verilog `when` conditions to qualify register fields.
- Recognize ADD, ADDI and the six branch instructions.
- Verify the resulting signals in Makerchip waveform, diagram and visualization views.

## Lab Roadmap

| Lab | Topic | Key signals |
|---|---|---|
| L1 | PC implementation | `$pc`, `$reset` |
| L2 | Instruction fetch | `$imem_rd_en`, `$imem_rd_addr`, `$instr` |
| L3 | Instruction types | `$is_r_instr`, `$is_i_instr`, `$is_s_instr`, `$is_b_instr`, `$is_u_instr`, `$is_j_instr` |
| L4 | Immediate decode | `$imm` |
| L5 | Instruction field extraction | `$opcode`, `$funct3`, `$funct7`, `$rs1`, `$rs2`, `$rd` |
| L6 | Field validity | `$rs1_valid`, `$rs2_valid`, `$rd_valid` |
| L7 | Individual instruction decode | `$dec_bits`, `$is_add`, `$is_addi`, `$is_beq`, `$is_bne`, `$is_blt`, `$is_bge`, `$is_bltu`, `$is_bgeu` |

---

## L1: Implementation Plan and Program Counter (PC)

The **program counter** stores the address of the instruction being fetched. RV32I base instructions are 32 bits (4 bytes), so the next sequential instruction address is `PC + 4`. At this stage, branch redirection is not yet part of the fetch-only design.

**Conceptual TL-Verilog:**

```tlv
|cpu
   @0
      $reset = *reset;
      $pc[31:0] = >>1$reset ? 32'b0 : >>1$pc + 32'd4;
```

- `@0` places the PC logic in stage 0.
- `>>1$pc` refers to the prior cycle's PC value.
- `>>1$reset` allows the PC to restart from address zero.
- Sequential values should be `0, 4, 8, 12, ...` after initialization.

### Reference Image

![Implementation plan and PC lab](images/L1_PC_implementation_01.png)

*Figure 1: Implementation plan and PC lab.*

### Verification

Check `$pc` in the waveform and confirm that it increases by 4 during sequential execution. Also inspect `$reset` to understand when the PC is initialized.

---

## L2: Instruction Fetch Logic

**Instruction fetch** uses the PC to select an instruction from instruction memory (`imem`). The memory read interface has two inputs and one output:

- `$imem_rd_en`: enables the memory read.
- `$imem_rd_addr`: selects an instruction word.
- `$imem_rd_data[31:0]`: supplies the 32-bit instruction.

Since the PC is byte-addressed and the memory is indexed by 32-bit instruction words, the two least significant address bits are omitted for aligned instructions.

```tlv
|cpu
   @0
      $imem_rd_en = !$reset;
      $imem_rd_addr[M4_IMEM_INDEX_CNT-1:0] =
         $pc[M4_IMEM_INDEX_CNT+1:2];
   @1
      $instr[31:0] = $imem_rd_data[31:0];
```

The memory macro is enabled in the CPU scope:

```tlv
|cpu
   m4+imem(@1)
```

### Reference Images

![Instruction fetch implementation diagram](images/L2_instruction_fetch_01.png)

*Figure 1: Instruction fetch implementation diagram.*

![Instruction fetch lab reference](images/L2_instruction_fetch_02.png)

*Figure 2: Instruction fetch lab reference.*

![Makerchip fetch waveform or implementation evidence](images/L2_instruction_fetch_03.png)

*Figure 3: Makerchip fetch waveform or implementation evidence.*

![Makerchip fetch design or visualization evidence](images/L2_instruction_fetch_04.png)

*Figure 4: Makerchip fetch design or visualization evidence.*

### What to Check

1. `$imem_rd_en` becomes active after reset.
2. `$imem_rd_addr` follows the word address derived from `$pc`.
3. `$instr` changes to match the instruction at the requested address.
4. Observe the pipeline stage relationship between the PC and the fetched instruction.

**Important:** A changing `$instr` indicates fetching, not execution. The ALU and register file are introduced later.

---

## L3: Decode RISC-V Instruction Types (R, I, S, B, U, J)

The instruction type determines how the remaining instruction bits should be interpreted. The opcode occupies bits `[6:0]`, while bits `[6:2]` are useful for recognizing major RV32I instruction groups.

| Type | Purpose | Example |
|---|---|---|
| R | Register-register operations | `ADD` |
| I | Immediate arithmetic, loads, JALR | `ADDI` |
| S | Stores | `SW` |
| B | Conditional branches | `BLT` |
| U | Upper immediate instructions | `LUI` |
| J | Jump instruction | `JAL` |

**Example type detection for the program's instruction families:**

```tlv
$is_r_instr = ($instr[6:2] == 5'b01100);
$is_b_instr = ($instr[6:2] == 5'b11000);
$is_i_instr = ($instr[6:2] == 5'b00100);
```

These are illustrative matches for the common integer R-type, branch and arithmetic-immediate opcodes, not a complete classifier for every RV32I instruction. The full workshop lab extends the conditions to cover the other families.

### Reference Images

![RISC-V instruction type decoding reference](images/L3_instruction_types_01.png)

*Figure 1: RISC-V instruction type decoding reference.*

![Instruction type decode implementation or waveform](images/L3_instruction_types_02.png)

*Figure 2: Instruction type decode implementation or waveform.*

### Verification

- For `ADD`, expect `$is_r_instr = 1`.
- For `ADDI`, expect `$is_i_instr = 1`.
- For `BLT`, expect `$is_b_instr = 1`.
- In the supplied sum program, S, U and J types are not exercised by its valid instructions.

---

## L4: Instruction Immediate Decode

An **immediate** is a constant encoded inside an instruction. Its bits appear in different locations depending on the instruction format. The immediate generator collects these bits into a signed or unsigned 32-bit value as appropriate.

### Bit Layouts

- **I-type:** `instr[31:20]`, sign-extended from bit 31.
- **S-type:** `{instr[31:25], instr[11:7]}`, sign-extended.
- **B-type:** `{instr[31], instr[7], instr[30:25], instr[11:8], 1'b0}`, sign-extended.
- **U-type:** `{instr[31:12], 12'b0}`.
- **J-type:** `{instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}`, sign-extended.

### Example TL-Verilog

```tlv
$imm[31:0] =
   $is_i_instr ? {{21{$instr[31]}}, $instr[30:20]} :
   $is_s_instr ? {{21{$instr[31]}}, $instr[30:25], $instr[11:7]} :
   $is_b_instr ? {{20{$instr[31]}}, $instr[7], $instr[30:25],
                  $instr[11:8], 1'b0} :
   $is_u_instr ? {$instr[31:12], 12'b0} :
   $is_j_instr ? {{12{$instr[31]}}, $instr[19:12], $instr[20],
                  $instr[30:21], 1'b0} :
   32'b0;
```

The replication counts preserve the full 32-bit width. For branch and jump immediates, the low bit is zero because their offsets are aligned to two-byte boundaries.

### Reference Images

![Immediate bit placement for RISC-V formats](images/L4_immediate_decode_01.png)

*Figure 1: Immediate bit placement for RISC-V formats.*

![Immediate decode implementation or waveform](images/L4_immediate_decode_02.png)

*Figure 2: Immediate decode implementation or waveform.*

### Verification

- `ADDI r13, r13, 1` should produce `$imm = 1`.
- `ADDI r12, r10, 10` should produce `$imm = 10`.
- The loop's `BLT` with an offset of `-8` should produce `$imm = 0xFFFFFFF8` (32-bit two's complement).
- R-type instructions have no encoded immediate; the implementation can use a default zero for `$imm`.

---

## L5: Decode Other Instruction Fields

The 32-bit instruction word contains fixed-position fields. Extracting them makes the register file and instruction decoder easier to connect.

| Field | Bits | Meaning |
|---|---|---|
| `$opcode` | `[6:0]` | Instruction class |
| `$rd` | `[11:7]` | Destination register index |
| `$funct3` | `[14:12]` | Function selector |
| `$rs1` | `[19:15]` | First source register index |
| `$rs2` | `[24:20]` | Second source register index |
| `$funct7` | `[31:25]` | Additional operation selector |

```tlv
$opcode[6:0] = $instr[6:0];
$rd[4:0] = $instr[11:7];
$funct3[2:0] = $instr[14:12];
$rs1[4:0] = $instr[19:15];
$rs2[4:0] = $instr[24:20];
$funct7[6:0] = $instr[31:25];
```

These are **bit-field extractions**. Whether a particular field actually represents a register depends on the instruction type, which is handled in L6.

### Reference Images

![Instruction formats and fixed field positions](images/L5_instruction_fields_01.png)

*Figure 1: Instruction formats and fixed field positions.*

![Instruction field extraction lab reference](images/L5_instruction_fields_02.png)

*Figure 2: Instruction field extraction lab reference.*

### Verification

For `ADD r14, r13, r14`, check `$rd = 14`, `$rs1 = 13`, and `$rs2 = 14`. For `ADDI`, bits `[24:20]` belong to the immediate, so they should not be interpreted as a valid second source register.

---

## L6: Instruction Field Validity Using `when`

Not every instruction format uses every register field. **Validity signals** indicate when `rs1`, `rs2` or `rd` are meaningful. TL-Verilog `when` conditions express this explicitly.

```tlv
$rs1_valid = $is_r_instr || $is_i_instr || $is_s_instr || $is_b_instr;
$rs2_valid = $is_r_instr || $is_s_instr || $is_b_instr;
$rd_valid  = $is_r_instr || $is_i_instr || $is_u_instr || $is_j_instr;

?$rs1_valid
   $rs1[4:0] = $instr[19:15];
?$rs2_valid
   $rs2[4:0] = $instr[24:20];
?$rd_valid
   $rd[4:0] = $instr[11:7];
```

For the formats covered here, these conditions help prevent treating immediate bits as register indices. Later register-file connections use these validity signals to enable the appropriate read or write ports.

### Reference Images

![Register-field validity concept](images/L6_field_validity_01.png)

*Figure 1: Register-field validity concept.*

![TL-Verilog when condition example](images/L6_field_validity_02.png)

*Figure 2: TL-Verilog when condition example.*

![Field validity lab waveform or design evidence](images/L6_field_validity_03.png)

*Figure 3: Field validity lab waveform or design evidence.*

### Validity Examples

| Instruction | `rs1_valid` | `rs2_valid` | `rd_valid` |
|---|---:|---:|---:|
| ADD | 1 | 1 | 1 |
| ADDI | 1 | 0 | 1 |
| BLT | 1 | 1 | 0 |

---

## L7: Decode Individual Instructions

Instruction **type decoding** only identifies a broad family. To recognize a specific operation, the lab combines the opcode with `funct3` and a relevant function bit (`funct7[5]`).

```tlv
$dec_bits[10:0] = {$funct7[5], $funct3, $opcode};

$is_add  = $dec_bits ==? 11'b0_000_0110011;
$is_addi = $dec_bits ==? 11'bx_000_0010011;

$is_beq  = $dec_bits ==? 11'bx_000_1100011;
$is_bne  = $dec_bits ==? 11'bx_001_1100011;
$is_blt  = $dec_bits ==? 11'bx_100_1100011;
$is_bge  = $dec_bits ==? 11'bx_101_1100011;
$is_bltu = $dec_bits ==? 11'bx_110_1100011;
$is_bgeu = $dec_bits ==? 11'bx_111_1100011;
```

The `==?` operator is a **case-equality comparison with don't-care bits on the right-hand pattern**. For example, `x` in the branch patterns means that bit is not used to distinguish the branch operation.

### Reference Images

![Individual RV32I instruction decode reference](images/L7_individual_decode_01_1.png)

*Figure 1: Individual RV32I instruction decode reference.*

![Instruction decode implementation reference](images/L7_individual_decode_01_2.png)

*Figure 2: Instruction decode implementation reference.*

### Verification

The supplied sum-of-1-to-9 program uses `ADD`, `ADDI` and `BLT`. In the waveform, the corresponding `$is_add`, `$is_addi` or `$is_blt` flag should assert when that instruction is decoded. Other branch flags remain low for the valid instructions in this particular program.

---

## End-to-End Fetch and Decode Checklist

1. **Reset and PC:** `$pc` starts at the expected address and increments by 4 for sequential fetch.
2. **Memory interface:** `$imem_rd_en` and `$imem_rd_addr` request the correct word.
3. **Instruction:** `$instr` matches the fetched 32-bit word.
4. **Type:** Exactly the appropriate format flag is asserted for each supported instruction.
5. **Immediate:** `$imm` is correctly assembled and sign-extended.
6. **Fields:** `$opcode`, `$funct3`, `$funct7`, `$rs1`, `$rs2` and `$rd` match their bit positions.
7. **Validity:** Source and destination register indices are enabled only when meaningful.
8. **Individual decode:** ADD, ADDI and BLT are recognized in the sample program.

## What We Learned

RV-D4SK2 connects the **PC and instruction memory** to a structured decoder. We learned how RISC-V encodes different instruction formats and how TL-Verilog extracts the fields and immediate values required for execution. This prepares the CPU for **RV-D4SK3: RISC-V Control Logic**, where the register file, ALU, write-back, and branches are connected.

## References and Image Attribution

- [RISC-V MYTH Workshop](https://github.com/stevehoover/RISC-V_MYTH_Workshop)
- `RV_Day_4.docx`, supplied Day 4 lab reference and Makerchip screenshots.

**Image publishing note:** All **16 original images** from the RV-D4SK2 section are stored in the adjacent `images/` folder. Upload this README and the entire `images/` folder together. GitHub will render each image using the relative links above.

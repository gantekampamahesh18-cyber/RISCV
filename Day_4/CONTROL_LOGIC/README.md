# RV-D4SK3: RISC-V Control Logic

> **Day 4 | Basic RISC-V CPU Micro-architecture | RISC-V MYTH Workshop**

## Overview

In RV-D4SK3, we extend the fetch-and-decode logic from RV-D4SK2 into a basic **RISC-V CPU datapath and control path**. The labs connect the register file, implement ADD/ADDI in the arithmetic logic unit (ALU), enable register write-back, calculate branch decisions and targets, and create a testbench for the example sum program.

**Image policy:** This README uses only the **circuit, block-diagram, and instructional reference images** from the supplied Day 4 document. Makerchip waveform and VIZ screenshots are intentionally excluded.

## Learning Objectives

- Connect the two register-file read ports to decoded source registers.
- Forward source values to the ALU.
- Implement arithmetic operations for ADD and ADDI.
- Write results back to valid destination registers, excluding `x0`.
- Understand register-file storage as an array of registers.
- Compare operands for conditional branches and calculate branch targets.
- Check the final sum through a simple Makerchip testbench.

## Labs at a Glance

| Lab | Topic | Main signals |
|---|---|---|
| L1 | Register File Read, Part 1 | `$rf_rd_en1`, `$rf_rd_en2`, `$rf_rd_index1`, `$rf_rd_index2` |
| L2 | Register File Read, Part 2 | `$src1_value`, `$src2_value` |
| L3 | ALU Operations | `$is_add`, `$is_addi`, `$imm`, `$result` |
| L4 | Register File Write | `$rf_wr_en`, `$rf_wr_index`, `$rf_wr_data` |
| L5 | Array and Register File Details | `x0`–`x31`, register-file ports |
| L6 | Branch Conditions | `$taken_br`, source operands |
| L7 | Branch Target and PC Update | `$br_tgt_pc`, `$pc` |
| L8 | Simple Testbench | `*passed`, `*failed`, `x10` |

---

## L1: Register File Read, Part 1

### Concept

RISC-V has 32 integer registers (`x0` through `x31`). The workshop register file provides **two read ports and one write port**, allowing an instruction to read both source operands. The decoder supplies the indices `rs1` and `rs2`, while validity flags tell the register file whether each read is needed.

![Register file read interface and input signals](images/L1_register_file_read.png)

*Register file read interface and input signals.*

### Key Connections

```tlv
// Inside |cpu @1, after instruction field decoding:
$rf_rd_en1 = $rs1_valid;
$rf_rd_en2 = $rs2_valid;
$rf_rd_index1[4:0] = $rs1_valid ? $rs1 : 5'b0;
$rf_rd_index2[4:0] = $rs2_valid ? $rs2 : 5'b0;

// Read-only stage: keep write disabled until L4.
$rf_wr_en = 1'b0;
$rf_wr_index[4:0] = 5'b0;
$rf_wr_data[31:0] = 32'b0;
```

Enable the register file macro within the CPU scope:

```tlv
|cpu
   m4+rf(@1, @1)
```

- `$rf_rd_en1` and `$rf_rd_en2` enable the read ports.
- `$rf_rd_index1` and `$rf_rd_index2` choose the source registers.
- `$rf_rd_data1` and `$rf_rd_data2` return their stored values.
- For the lab's initial simulation setup, registers may contain their index values (for example, `x5 = 5`), making read operations easy to inspect before write-back is enabled.

**Example:** For `ADD r14, r13, r14`, the read indices are `13` and `14`. The observed data depends on the register file's current contents.

---

## L2: Register File Read, Part 2

### Concept

The read outputs become **source operand values** for the ALU and branch comparisons. This is a connection step: it does not perform arithmetic by itself.

![CPU datapath showing source register values entering the ALU](images/L2_register_file_read_part2.png)

*CPU datapath showing source register values entering the ALU.*

### TL-Verilog

```tlv
$src1_value[31:0] = $rf_rd_data1[31:0];
$src2_value[31:0] = $rf_rd_data2[31:0];
```

The dataflow is:

1. Decode the instruction's `rs1` and `rs2` fields.
2. Enable the appropriate register-file read ports.
3. Read the values stored in those registers.
4. Connect the outputs to `$src1_value` and `$src2_value`.

**Check:** `$src1_value` must match `$rf_rd_data1`, and `$src2_value` must match `$rf_rd_data2` for active reads.

---

## L3: ALU Operations for ADD and ADDI

### Concept

The **arithmetic logic unit** performs the instruction's arithmetic operation. This lab starts with two addition instructions:

- **ADD:** adds two register values: `rd = rs1 + rs2`.
- **ADDI:** adds a register value and a sign-extended immediate: `rd = rs1 + imm`.

![ALU datapath and ADD or ADDI result selection](images/L3_ALU.png)

*ALU datapath and ADD or ADDI result selection.*

### TL-Verilog

```tlv
$result[31:0] =
   $is_addi ? ($src1_value + $imm) :
   $is_add  ? ($src1_value + $src2_value) :
              32'b0;
```

The `$is_add` and `$is_addi` signals are produced by the instruction decoder. Only one of these paths should be selected for a correctly decoded ADD or ADDI instruction.

### Worked Examples

- `ADD r14, r13, r14`: if `r13 = 13` and `r14 = 14`, the result is `27`.
- `ADDI r13, r13, 1`: if `r13 = 13`, the result is `14`.

These are **illustrative operand values**, not a claim that the full sum program has already executed correctly.

---

## L4: Register File Write

### Concept

After the ALU computes a result, it must be stored in the instruction's **destination register** (`rd`). A write is enabled only for an instruction that produces a register result and has a valid, nonzero destination.

![Register file write interface and destination control](images/L4_register_file_write.png)

*Register file write interface and destination control.*

### TL-Verilog

```tlv
$rf_wr_en = $rd_valid &&
            ($rd != 5'b00000) &&
            ($is_add || $is_addi) &&
            !$reset;

$rf_wr_index[4:0] = $rd_valid ? $rd : 5'b0;
$rf_wr_data[31:0] = $result;
```

### Why Check `rd != 0`?

In RISC-V, **register `x0` always reads as zero**. Writes to `x0` must have no architectural effect. Disabling writes to destination index zero enforces this rule at the write interface.

### Verification Points

- For `ADDI r13, r13, 1`, `$rf_wr_index = 13` and `$rf_wr_data` should equal the ALU result.
- For `ADD r10, r14, r0`, the write index is `10` and the write data is the sum held in `r14` plus zero.
- Branch instructions must not write an ALU result into a destination register.

> **Implementation note:** This lab uses the same-stage register-file macro `m4+rf(@1, @1)` from the workshop shell. Ensure read/write timing matches the macro's interface when integrating the complete CPU.

---

## L5: Concept of Arrays and Register File Details

### Concept

A register file can be modeled as an **array of storage locations**. Each integer register has a 5-bit index and a 32-bit value. A read index selects the requested location, while the write port updates one selected register when enabled.

![Register file array organization and internal read or write selection](images/L5_register_file_arrays.png)

*Register file array organization and internal read or write selection.*

### Main Ideas

- **32 entries:** indexed by 5-bit addresses (`0` to `31`).
- **32-bit data width:** each entry holds a 32-bit integer value.
- **Two read ports:** the processor can obtain `rs1` and `rs2` in the same instruction.
- **One write port:** one destination register is updated when write-back is enabled.
- **Special register `x0`:** always reads zero in a compliant RISC-V implementation.

This array model explains how a compact index field in the instruction can select a full 32-bit operand.

---

## L6: Implementing Branch Instructions

### Concept

A **conditional branch** changes control flow when a comparison between source registers is true. The decoder identifies which comparison is required, and the branch logic produces `$taken_br`.

![Branch comparison logic and supported branch conditions](images/L6_branch_conditions.png)

*Branch comparison logic and supported branch conditions.*

### Supported Branches

| Instruction | Condition |
|---|---|
| BEQ | `rs1 == rs2` |
| BNE | `rs1 != rs2` |
| BLT | signed `rs1 < rs2` |
| BGE | signed `rs1 >= rs2` |
| BLTU | unsigned `rs1 < rs2` |
| BGEU | unsigned `rs1 >= rs2` |

### Example Branch Decision Logic

```tlv
$taken_br =
   $is_beq  ? ($src1_value == $src2_value) :
   $is_bne  ? ($src1_value != $src2_value) :
   $is_blt  ? (signed'($src1_value) < signed'($src2_value)) :
   $is_bge  ? (signed'($src1_value) >= signed'($src2_value)) :
   $is_bltu ? ($src1_value < $src2_value) :
   $is_bgeu ? ($src1_value >= $src2_value) :
              1'b0;
```

**Signed versus unsigned:** Signed comparisons interpret the top bit as the sign bit. Unsigned comparisons interpret the same 32 bits as a nonnegative number. These distinctions matter when operands contain negative values.

> The `signed'(...)` cast is used here instead of `$signed(...)` because the latter was interpreted as a TL-Verilog signal in the earlier Makerchip attempt.

---

## L7: Completing Branch Implementation

### Branch Target Address

A branch's immediate encodes a signed offset from the **branch instruction's PC**. The branch target is calculated as:

`branch_target = branch_PC + sign_extended_branch_immediate`

![Branch target PC computation and next-PC selection](images/L7_branch_target_PC.png)

*Branch target PC computation and next-PC selection.*

### TL-Verilog

```tlv
// Stage @1: current instruction's branch target
$br_tgt_pc[31:0] = $pc + $imm;

// Stage @0: select the next PC from prior-cycle branch result
$pc[31:0] =
   >>1$reset    ? 32'b0 :
   >>1$taken_br ? >>1$br_tgt_pc :
                  >>1$pc + 32'd4;
```

### What Happens During the Loop?

The workshop program uses `BLT r13, r12, -8` to repeat its loop while `r13` is less than `r12` (`10`). When the condition is true, `$taken_br` selects the branch target instead of the next sequential PC. When the condition becomes false, execution proceeds to the final instruction that copies the sum into `r10`.

**Important integration check:** `$pc` and `$imm` must correspond to the **same instruction** when computing `$br_tgt_pc`. A PC/instruction pipeline misalignment can produce an incorrect branch target even if the comparison is correct.

---

## L8: Creating a Simple Testbench

### Concept

The final lab adds a **pass condition** to detect when the sample program produces the correct result. The program sums integers `1` through `9` and stores the result in `x10` (`a0`).

![Testbench condition for checking the final sum in register x10](images/L8_testbench.png)

*Testbench condition for checking the final sum in register x10.*

### Expected Result

`1 + 2 + 3 + 4 + 5 + 6 + 7 + 8 + 9 = 45`

- Decimal: **45**
- Hexadecimal: **`0x0000002D`**
- Destination register: **`x10` / `a0`**

### Testbench Expression From the Lab

```tlv
*passed = |cpu/xreg[10]>>5$value == (1+2+3+4+5+6+7+8+9);
*failed = 1'b0;
```

The workshop uses the register-file hierarchy to observe the stored value. The exact hierarchy and cycle alignment must match the included shell and compiled design.

### What to Verify

1. The program enters and repeats the addition loop.
2. Register `r13` increases toward `10`.
3. Register `r14` accumulates the running sum.
4. The branch stops being taken when the loop condition is false.
5. The final instruction writes **45** into `x10`.
6. Makerchip's log reports a **pass** only when the testbench condition is satisfied.

> **Verification status:** 45 is the **expected result**. This README does not claim that the uploaded implementation has been independently executed or that the testbench has passed.

---

## End-to-End Datapath Summary

The Day 4 CPU control path ties the blocks together:

1. **Fetch:** The PC selects the instruction.
2. **Decode:** Instruction type, fields and immediate are extracted.
3. **Read registers:** Valid source indices select register-file values.
4. **Execute:** The ALU computes ADD/ADDI results; branch logic compares operands.
5. **Write back:** Arithmetic results update the destination register, except `x0`.
6. **Choose next PC:** A taken branch selects its target; otherwise the PC advances sequentially.
7. **Test:** The example program's final `x10` value is checked against 45.

## Learning Outcomes

Completing RV-D4SK3 provides practical understanding of register-file port control, ALU operand selection, write-back enable logic, signed and unsigned branch conditions, next-PC selection, and testbench-based verification. Together with RV-D4SK1 and RV-D4SK2, these labs form a foundation for more advanced RISC-V CPU design.

## References

- [RISC-V MYTH Workshop](https://github.com/stevehoover/RISC-V_MYTH_Workshop)
- User-provided `RV_Day_4.docx`, section **RV-D4SK3 - RISC-V control logic**.

**GitHub publishing note:** The eight reference images are stored under `images/` beside this README. Upload the entire folder to preserve the relative image paths. **Waveform and VIZ screenshots were intentionally excluded.**

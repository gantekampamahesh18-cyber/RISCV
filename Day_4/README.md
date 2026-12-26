# RV-D4SK1: Introduction to Simple RISC-V Micro-architecture

## Overview

This section introduces the **single-cycle RISC-V CPU micro-architecture** and the **starting TL-Verilog project** used throughout the Day 4 labs. Before implementing fetch, decode, and control logic, we identify the CPU's main functional blocks and understand the structure of the supplied Makerchip starter code.

## Learning Objectives

- Recognize the major components of a simple RISC-V CPU.
- Understand the instruction flow through the datapath.
- Identify the roles of the program counter, instruction memory, register file, ALU, and control logic.
- Become familiar with the TL-Verilog starter template and Makerchip project layout.

## L1: Micro-architecture of a Single-Cycle RISC-V CPU

A **micro-architecture** describes how the CPU's hardware blocks work together to execute the instructions defined by the RISC-V instruction set architecture (ISA).

In a simple single-cycle design, one instruction progresses through the main datapath during a clock cycle. The diagram below provides the conceptual starting point for the workshop.

![Single-cycle RISC-V CPU micro-architecture](images/01_single_cycle_cpu_architecture.png)

### Main Functional Blocks

| Component | Purpose |
|---|---|
| Program Counter (PC) | Holds the address of the instruction to fetch next. |
| Instruction Memory | Supplies the encoded instruction at the requested address. |
| Instruction Decoder | Interprets opcode and other instruction fields to determine the required operation. |
| Register File | Stores general-purpose registers and provides operands through read ports. |
| ALU | Performs arithmetic and logical operations such as ADD and ADDI. |
| Write-back Path | Returns a computed value to a destination register when required. |
| Branch Control | Decides whether execution proceeds sequentially or jumps to a branch target. |

### Conceptual Instruction Flow

1. **Fetch:** The PC selects an instruction from instruction memory.
2. **Decode:** The instruction is classified and its source/destination fields are extracted.
3. **Read operands:** Source register values are read from the register file.
4. **Execute:** The ALU computes the required result or branch comparison.
5. **Write back / update PC:** The result is stored when appropriate and the next instruction address is selected.

> **Note:** The diagram is an introduction to the datapath. Later labs implement and connect these blocks incrementally using TL-Verilog.

## L2: Starting Point Code for RISC-V Labs, Part 1

The workshop provides a starter code template for the RISC-V CPU. It contains the TL-Verilog/M4 setup and an example RISC-V program, allowing the later labs to focus on CPU logic rather than building the simulation shell from scratch.

![Starting point code, part 1, first reference image](images/02_starter_code_part1_a.png)

![Starting point code, part 1, second reference image](images/03_starter_code_part1_b.png)

### What to Notice

- `\m4_TLV_version 1d: tl-x.org` selects the TL-Verilog version.
- `m4_include_lib(...)` includes the workshop's RISC-V helper library.
- `m4_makerchip_module` provides the Makerchip module wrapper.
- `\TLV` marks the TL-Verilog section.
- `m4_asm(...)` constructs instructions for the sample program.
- `m4_define_hier(['M4_IMEM'], M4_NUM_INSTRS)` configures instruction-memory hierarchy information.

### Example Program

The supplied program is designed to add the integers from **1 to 9**. Registers used in the program include:

| Register | Role |
|---|---|
| `r10` (`a0`) | Holds the final sum. |
| `r12` (`a2`) | Holds the loop limit of 10. |
| `r13` (`a3`) | Holds the incrementing counter. |
| `r14` (`a4`) | Holds the running sum. |

The **expected** final value in `r10` is **45** (`0x0000002D`). This is a target for later functional verification, not a result established by the starter template alone.

## L3: Starting Point Code for RISC-V Labs, Part 2

The second part of the starting code shows where the CPU logic and supporting memory/visualization components are placed.

![Starting point code, part 2, first reference image](images/04_starter_code_part2_a.png)

![Starting point code, part 2, second reference image](images/05_starter_code_part2_b.png)

### TL-Verilog Structure

```tlv
|cpu
   @0
      $reset = *reset;

      // CPU logic is added here in subsequent labs.
```

- **`|cpu`** declares the CPU pipeline scope.
- **`@0`, `@1`, ...** designate pipeline stages in TL-Verilog.
- **`$reset`** is a pipeline signal used to initialize processor behavior.
- **`$pc`, `$instr`, `$result`**, and other signals are introduced as the CPU implementation develops.

### Supporting Macros

The starter shell provides macro instantiations for key resources:

```tlv
|cpu
   // m4+imem(@1)     // Instruction memory
   // m4+rf(@1, @1)   // Register file
   // m4+dmem(@4)     // Data memory

// m4+cpu_viz(@4)     // CPU visualization
```

The commented lines above are **illustrative**. Individual labs enable the needed macros and connect their interfaces. Stage numbers must match the actual design.

### Simulation and Visualization

Makerchip helps inspect:

- **Waveforms:** Signal changes over simulation cycles.
- **Design/diagram view:** The generated CPU logic and connections.
- **VIZ:** The processor visualization when enabled by the workshop shell.
- **Log:** Compilation and simulation messages.

The screenshots in this section come from the supplied Day 4 reference document. They are included as local files so GitHub can display them directly.

## What We Learned

By the end of RV-D4SK1, we had a conceptual picture of the single-cycle CPU and understood how the workshop's starter TL-Verilog code is organized. This prepared us for **RV-D4SK2: Fetch and Decode**, where the PC, instruction fetch, and decoder are implemented.

## Reference

- [RISC-V MYTH Workshop](https://github.com/stevehoover/RISC-V_MYTH_Workshop)
- Day 4 reference document: `RV_Day_4.docx` (user-provided lab notes and screenshots)

> **GitHub image paths:** All five images are stored in the `images/` folder next to this README. Upload the README **and** the complete `images/` folder together to keep the images visible on GitHub.

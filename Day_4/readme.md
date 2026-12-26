# Day 4: Basic RISC-V CPU Micro-architecture

## Overview

Day 4 of the **RISC-V MYTH Workshop** focuses on building a basic RISC-V CPU micro-architecture using **TL-Verilog** and **Makerchip**. The labs introduce the processor datapath, implement instruction fetch and decode, and connect register-file, ALU, and branch-control logic. Each stage is explored through Makerchip design views and waveforms.

## Repository Structure

```text
Day_4 - Basic RISC-V CPU micro-architecture/
├── README.md
├── RV-D4SK1 - Introduction to Simple RISC-V Micro-architecture/
│   ├── README.md
│   └── images/
├── RV-D4SK2 - Fetch and decode/
│   ├── README.md
│   └── images/
└── RV-D4SK3 - RISC-V control logic/
    ├── README.md
    └── images/
```

## Topics Covered

### RV-D4SK1: Introduction to Simple RISC-V Micro-architecture
- Studied the single-cycle RISC-V CPU block diagram and datapath.
- Identified the program counter, instruction memory, decoder, register file, ALU, and write-back path.
- Explored the starter TL-Verilog code and the implementation plan.

### RV-D4SK2: Fetch and Decode
- Implemented program-counter updates and instruction-memory fetch.
- Identified R, I, S, B, U, and J instruction formats.
- Generated immediate values and extracted opcode, funct3, funct7, rs1, rs2, and rd fields.
- Added instruction-dependent register-field validity conditions.
- Decoded ADD, ADDI, and branch instructions.
- Inspected the results in Makerchip waveforms and design views.

### RV-D4SK3: RISC-V Control Logic
- Connected register-file read ports and source operand values.
- Implemented ADD and ADDI operations in the ALU.
- Added register-file write-back logic.
- Studied register-file arrays and their organization.
- Implemented conditional branches and branch-target PC updates.
- Added a simple testbench for the example program.

## Example Program

The workshop program adds the numbers **1 through 9** using RISC-V instructions and a loop.

**Expected result:** `1 + 2 + ... + 9 = 45` (`0x0000002D`), stored in register **x10 (a0)**.

> This is the expected program result. Confirm successful execution using the Makerchip simulation and testbench output.

## Tools and Technologies

- **RISC-V RV32I** instruction set
- **TL-Verilog** hardware description language
- **Makerchip** for simulation, waveform inspection, and visualization
- **SandPiper** for TL-Verilog compilation

## Learning Outcomes

By the end of Day 4, we practiced following the instruction path from fetch to decode, reading operands from the register file, computing ALU results, writing register values, and controlling the next PC through branches. The labs provide a foundation for later CPU pipeline work.

## Lab Evidence

The section folders will contain the detailed lab notes, TL-Verilog implementations, and the **Makerchip waveform, design, and visualization screenshots** captured during the exercises.

## Reference

- RISC-V MYTH Workshop: https://github.com/stevehoover/RISC-V_MYTH_Workshop

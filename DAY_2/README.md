# RISC-V -- Day 2

## Introduction to ABI and Basic Verification Flow

This document covers the Day 2 activities: Application Binary Interface
(ABI), RISC-V registers and calling conventions, instruction formats,
C-to-assembly function calls, and a basic RV32IM verification flow using
Icarus Verilog. Add terminal screenshots in the placeholders at the end.

------------------------------------------------------------------------

# RV-D2SK1 -- Application Binary Interface (ABI)

## 1. What is ABI?

An Application Binary Interface defines the machine-level conventions
that allow separately compiled software components to work together. It
is the interface between compiled software components and the execution
environment.

Users normally care about a program's appearance, functionality, and
output rather than its internal processor implementation. A car driver
uses the steering wheel, pedals, and dashboard without needing to
understand the engine's internal operation. Similarly, a programmer
follows ABI conventions without needing to manage processor circuitry.

## 2. API vs ABI

A simplified software stack is:

``` text
Application Program
       │
      API
       ▼
Standard Libraries
       │
Operating System
       │
      ISA (RISC-V / ARM / x86)
       │
    Hardware
```

**API -- Application Programming Interface:** the source-level interface
used by programmers. For example:

``` c
printf("Hello");
```

The programmer uses the function name, parameters, and return value
without needing to know its internal assembly implementation.

**ABI -- Application Binary Interface:** the binary-level convention. It
defines argument registers, return-value registers, stack layout and
alignment, data representations, and function calling conventions.

For a call such as `sum(10, 20)`, the standard RISC-V integer calling
convention passes the first two integer arguments in `a0` and `a1`; an
integer result is returned in `a0`.

## 3. Memory allocation, double words and XLEN

RISC-V has 32 integer registers, numbered `x0` through `x31`.

`XLEN` is the integer register width:

  Architecture     XLEN   Register width
  -------------- ------ ----------------
  RV32               32          32 bits
  RV64               64          64 bits

A double word in RV64 is 64 bits (8 bytes). `ld` loads a double word
from memory; `sd` stores one.

## 4. The 32 integer registers and ABI names

  Register    ABI name      Purpose
  ----------- ------------- ---------------------------------------
  `x0`        `zero`        Constant zero
  `x1`        `ra`          Return address
  `x2`        `sp`          Stack pointer
  `x3`        `gp`          Global pointer
  `x4`        `tp`          Thread pointer
  `x5–x7`     `t0–t2`       Temporary
  `x8`        `s0` / `fp`   Saved register / frame pointer
  `x9`        `s1`          Saved register
  `x10–x17`   `a0–a7`       Arguments; `a0–a1` also return values
  `x18–x27`   `s2–s11`      Saved registers
  `x28–x31`   `t3–t6`       Temporary

### Important register examples

**`x0` -- zero:** always reads as zero; writes do not change it.

``` asm
addi x5, x0, 10     # x5 = 0 + 10
```

**`x1` -- ra:** holds the return address for a function call.

``` asm
jal ra, myfunc
ret
```

**`x2` -- sp:** stack pointer. The stack is used for local data, saved
registers, and function-related storage.

``` asm
addi sp, sp, -16    # reserve 16 bytes
addi sp, sp, 16     # release 16 bytes
```

**`x3` -- gp:** global pointer, used by code-generation conventions to
access global/static data.

**`x4` -- tp:** thread pointer, used for thread-local storage.

**`t0–t6`:** scratch/temporary registers, which may be overwritten by a
function call.

**`s0–s11`:** saved registers. A function that uses one must restore its
previous value before returning. `s0` may also serve as the frame
pointer (`fp`).

**`a0–a7`:** argument registers. Up to eight integer arguments are
passed in these registers. Integer return values are placed in `a0` and,
if needed, `a1`.

## 5. Function call using ABI

C function:

``` c
int add(int x, int y)
{
    return x + y;
}
```

Caller:

``` asm
li a0, 10
li a1, 20
call add
```

Callee:

``` asm
add:
    add a0, a0, a1
    ret
```

The callee adds the arguments and returns 30 in `a0`.

## 6. Caller-saved and callee-saved registers

-   **Caller:** function making the call.
-   **Callee:** function being called.

Common caller-saved registers are `ra`, `t0–t6`, and `a0–a7`. If the
caller needs one of these values after a call, the caller must preserve
it.

``` asm
addi sp, sp, -16
sd   t0, 0(sp)
call func
ld   t0, 0(sp)
addi sp, sp, 16
```

Callee-saved registers are `s0–s11`. If the callee uses one, it must
restore the original value before returning. The stack pointer must also
be restored.

``` asm
addi sp, sp, -16
sd   s0, 8(sp)
# function work
ld   s0, 8(sp)
addi sp, sp, 16
ret
```

  Register group   Convention
  ---------------- -----------------------------------
  `a0–a7`          Arguments; caller-saved
  `t0–t6`          Temporary; caller-saved
  `ra`             Return address; caller-saved
  `s0–s11`         Saved; callee-saved
  `sp`             Stack pointer; restored by callee

## 7. Load, add and store instructions

Consider:

``` asm
ld   x8, 16(x23)
add  x8, x24, x8
sd   x8, 8(x23)
```

### `ld x8, 16(x23)` -- load double word

Reads 64 bits from address `x23 + 16` and places the value in `x8`.

``` text
x23 = 1000
Memory[1016] = 50
After load: x8 = 50
```

### `add x8, x24, x8` -- register addition

Performs `x8 = x24 + x8`.

``` text
x24 = 30
x8  = 50
After add: x8 = 80
```

### `sd x8, 8(x23)` -- store double word

Writes the value in `x8` to address `x23 + 8`.

``` text
x23 = 1000
x8  = 80
After store: Memory[1008] = 80
```

ABI aliases: `x8 = s0/fp`, `x23 = s7`, and `x24 = s8`. Therefore, the
instructions can also be written:

``` asm
ld   s0, 16(s7)
add  s0, s8, s0
sd   s0, 8(s7)
```

## 8. RISC-V instruction formats

Base RISC-V instructions are 32 bits wide, but fields are arranged
differently for different instruction types.

### I-type

Used by `ld`, `lw`, `addi`, and `jalr`.

``` text
31          20 19    15 14  12 11     7 6       0
+-------------+--------+------+--------+---------+
|  immediate  |  rs1   |funct3|   rd   | opcode  |
+-------------+--------+------+--------+---------+
```

For `ld x8, 16(x23)`: - Immediate = 16 - `rs1` = `x23`, the base-address
register - `rd` = `x8`, the destination - `funct3` and opcode identify
the load operation.

### R-type

Used by register operations such as `add`, `sub`, `and`, `or`, `xor`,
and `mul` (with the M extension).

``` text
31       25 24    20 19    15 14  12 11     7 6       0
+----------+--------+--------+------+--------+---------+
|  funct7  |  rs2   |  rs1   |funct3|   rd   | opcode  |
+----------+--------+--------+------+--------+---------+
```

For `add x8, x24, x8`: - `rs1` = `x24` - `rs2` = `x8` - `rd` = `x8` -
The operation is `rd = rs1 + rs2`.

### S-type

Used by `sb`, `sh`, `sw`, and `sd`.

``` text
31       25 24    20 19    15 14  12 11      7 6       0
+----------+--------+--------+------+---------+---------+
| imm[11:5]|  rs2   |  rs1   |funct3| imm[4:0]| opcode  |
+----------+--------+--------+------+---------+---------+
```

For `sd x8, 8(x23)`: - `rs1` = `x23`, base-address register - `rs2` =
`x8`, data register - Immediate = 8, split into `imm[11:5]` and
`imm[4:0]` - There is no `rd` because the instruction writes to memory,
not a destination register.

The store immediate is split to make room for both source-register
fields in the fixed-width instruction.

### Opcode, funct3 and funct7

-   `opcode` identifies the broad instruction class (load, store,
    branch, arithmetic, etc.).
-   `funct3` distinguishes operations within an instruction class.
-   `funct7` provides additional operation identification in formats
    that contain it.

### Complete load--add--store example

Given `x23 = 1000`, `x24 = 30`, and `Memory[1016] = 50`:

  Step   Instruction         Result
  ------ ------------------- ---------------------
  1      `ld x8, 16(x23)`    `x8 = 50`
  2      `add x8, x24, x8`   `x8 = 80`
  3      `sd x8, 8(x23)`     `Memory[1008] = 80`

**Exam points:** I-type is used for loads/immediate operations; R-type
for register-to-register operations; S-type for stores. `rd` is the
destination, `rs1` and `rs2` are sources, and the immediate is a
constant encoded in the instruction.

------------------------------------------------------------------------

# RV-D2SK2 -- Lab Work Using ABI Function Calls

## 1. Sum from 1 to N using assembly

### Algorithm from the supplied flow

``` text
sum = 0
i = 0
count = 10

while (i < count)
{
    sum = sum + i
    i = i + 1
}
return sum
```

### Equivalent C program

``` c
int main()
{
    int i = 0;
    int sum = 0;
    int count = 10;

    while (i < count)
    {
        sum = sum + i;
        i++;
    }

    return sum;
}
```

### Register mapping

  Register   Meaning
  ---------- -------------------
  `a0`       Return value
  `a1`       Input count
  `a2`       Copy of count
  `a3`       Loop variable `i`
  `a4`       Running sum

### Assembly program

``` asm
main:
    addi a4, zero, 0      # sum = 0
    addi a3, zero, 0      # i = 0
    addi a2, zero, 10     # count = 10

LOOP:
    add  a4, a4, a3       # sum += i
    addi a3, a3, 1        # i++
    blt  a3, a2, LOOP     # repeat if i < count

    add  a0, a4, zero     # return value in a0
    ret
```

### Explanation and dry run

-   `addi a4, zero, 0` initializes the sum.
-   `addi a3, zero, 0` initializes `i`.
-   `addi a2, zero, 10` sets the count.
-   `add a4, a4, a3` adds the current `i` to the sum.
-   `addi a3, a3, 1` increments `i`.
-   `blt a3, a2, LOOP` repeats while `i < count`.
-   The result is copied to `a0`, the ABI return register.

    Iteration   `i` added   Running sum
  ----------- ----------- -------------
            1           0             0
            2           1             1
            3           2             3
            4           3             6
            5           4            10
            6           5            15
            7           6            21
            8           7            28
            9           8            36
           10           9            45

At the end, `i = 10`; `10 < 10` is false. Therefore `a4 = 45` and
`a0 = 45`.

**Loop-bound note:** This supplied loop calculates
`0 + 1 + ... + 9 = 45`. The sum `1 + 2 + ... + 10` would be 55. The two
ranges should not be confused.

## 2. Review of an assembly function call

A C caller passes integer arguments in `a0`, `a1`, and subsequent
argument registers. The assembly callee reads those registers, puts its
integer result in `a0`, and returns with `ret`.

## 3. Simulate a C program that calls an assembly function

### C file: `1to9_custom.c`

``` c
#include <stdio.h>

extern int load(int x, int y);

int main() {
    int result = 0;
    int count = 9;
    result = load(0x0, count + 1);
    printf("Sum of number from 1 to %d is %d\n", count, result);
}
```

`load()` is implemented in assembly. The call passes `0` and `10`,
because `count + 1` equals 10. These arguments arrive in `a0` and `a1`.
The returned integer is read from `a0`.

### Assembly file: `less.S`

``` asm
.section .text
.globl load
.type load, @function

load:
    add     a4, a0, zero    # Initialize sum register a4 with 0
    add     a2, a0, a1      # Copy count (10) into a2
    add     a3, a0, zero    # Initialize loop variable a3 with 0

loop:
    add     a4, a3, a4      # Add current loop value to sum
    addi    a3, a3, 1       # Increment loop variable
    blt     a3, a2, loop    # Repeat while a3 < a2
    add     a0, a4, zero    # Return result in a0
    ret
```

The assembly routine adds values 0 through 9, producing 45. The C
variable `count` is 9, so the supplied `printf` text says "from 1 to 9"
even though the assembly routine adds 0 through 9. The displayed wording
and the actual arithmetic range are therefore not identical.

------------------------------------------------------------------------

# RV-D2SK3 -- Basic Verification Flow Using Icarus Verilog

## 1. Run a C program on a RISC-V CPU

### Architecture

``` text
       Memory
          │
          ▼
      RISC-V CPU
          │
          ▼
       Display
```

The CPU is described in Verilog. Memory contains the machine-code
representation of the program. The CPU fetches and executes those
instructions, and the result is made available to the output/display
logic.

## 2. What is Verilog?

Verilog is a Hardware Description Language (HDL) used to describe
digital hardware, including processors, registers, ALUs, memory
interfaces, and control units.

Example:

``` verilog
always @(posedge clk)
begin
    pc <= pc + 4;
end
```

This example updates the program counter on a rising clock edge. A
complete CPU also requires instruction-fetch, decode, execution, and
control logic.

## 3. From C program to a memory HEX file

The CPU does not execute C source code directly. The source must be
compiled and converted into machine code.

``` text
C Program
   ↓
Compiler
   ↓
Assembly
   ↓
Assembler
   ↓
Machine Code
   ↓
HEX / Memory Image
   ↓
Instruction Memory
```

### Compilation

A compiler translates C statements into assembly. For example,
initialization may produce:

``` asm
addi a4, zero, 0
addi a3, zero, 0
```

### Assembling and HEX conversion

The assembler encodes assembly instructions as machine-code bits. A
32-bit instruction is often represented as eight hexadecimal digits in a
memory image.

Example bit pattern and hexadecimal representation from the supplied
notes:

``` text
00000000000000000111000000010011
0x00007013
```

Example memory-image lines:

``` text
00007013
00100693
00d70733
```

The exact values depend on the instructions and their encodings.

## 4. Loading the program into memory

The memory image is loaded into instruction memory. The processor
fetches instruction data using the program counter.

Simplified illustration:

  Address    Instruction
  ---------- --------------------
  `0x0000`   `addi a4, zero, 0`
  `0x0004`   `addi a3, zero, 0`
  `0x0008`   `add a4, a4, a3`

## 5. Fetch--Decode--Execute cycle

1.  **Fetch:** read the instruction from memory using the program
    counter.
2.  **Decode:** interpret opcode, register fields, immediate, and
    function fields.
3.  **Execute:** perform the operation using the ALU, registers, memory
    interface, or control logic.

For example:

``` asm
addi a3, a3, 1
```

performs:

``` text
a3 = a3 + 1
```

The loop program repeatedly executes:

``` asm
add  a4, a3, a4
addi a3, a3, 1
blt  a3, a2, loop
```

until the branch condition is false.

## 6. Displaying the result

The assembly function places its integer return value in `a0`. The
surrounding C program or testbench/output logic can then make the result
visible.

For the loop that adds 0 through 9:

``` text
0 + 1 + 2 + 3 + 4 + 5 + 6 + 7 + 8 + 9 = 45
a0 = 45
```

The exact display mechanism depends on the supplied testbench and
support files.

## 7. Complete basic verification flow

``` text
Write C Program
      ↓
Compile with RISC-V GCC
      ↓
Generate Assembly / Object Files
      ↓
Link the Program
      ↓
Generate ELF Files
      ↓
Convert ELF to Verilog Memory Format
      ↓
Combine Startup and Firmware Images
      ↓
Convert HEX8 to HEX32
      ↓
Load the Memory Image in the Testbench
      ↓
Run Verilog Simulation with Icarus Verilog
      ↓
Observe CPU Execution and Result
```

## 8. Icarus Verilog

Icarus Verilog is an open-source Verilog simulator. It compiles Verilog
design and testbench files into a simulation executable.

General command form:

``` bash
iverilog -o testbench <verilog_source_files>
```

The actual Verilog source and testbench filenames must be supplied.

## 9. RV32IM build script: `rv32im.sh`

The following is the supplied build sequence, formatted for readability.
It compiles the C and assembly files for RV32IM, links the firmware,
generates memory-image files, converts HEX8 to HEX32, and compiles the
Verilog testbench.

``` bash
# Compile C source for RV32IM
riscv64-unknown-elf-gcc -c -mabi=ilp32 -march=rv32im -o 1to9_custom.o 1to9_custom.c

# Compile assembly function
riscv64-unknown-elf-gcc -c -mabi=ilp32 -march=rv32im -o load.o load.S

# Compile system-call support
riscv64-unknown-elf-gcc -c -mabi=ilp32 -march=rv32im -o syscalls.o syscalls.c

# Link firmware
riscv64-unknown-elf-gcc -mabi=ilp32 -march=rv32im -Wl,--gc-sections -o firmware.elf load.o 1to9_custom.o syscalls.o -T riscv.ld -lstdc++

chmod -x firmware.elf

# Build startup ELF
riscv64-unknown-elf-gcc -mabi=ilp32 -march=rv32im -nostdlib -o start.elf start.S -T start.ld -lstdc++

chmod -x start.elf

# Convert ELF files to Verilog memory format
riscv64-unknown-elf-objcopy -O verilog start.elf start.tmp
riscv64-unknown-elf-objcopy -O verilog firmware.elf firmware.tmp

# Combine startup and firmware images
cat start.tmp firmware.tmp > firmware.hex

# Convert HEX8 to HEX32
python3 hex8tohex32.py firmware.hex > firmware32.hex

# Remove temporary files
rm -f start.tmp firmware.tmp

# Compile the Verilog testbench
iverilog -o testbench
```

### Explanation of the commands

  -----------------------------------------------------------------------
  Command / option                    Purpose
  ----------------------------------- -----------------------------------
  `-c`                                Compile source into an object file
                                      without linking

  `-mabi=ilp32`                       Select the ILP32 ABI: 32-bit `int`,
                                      `long`, and pointer types

  `-march=rv32im`                     Target RV32 with the I and M
                                      extensions

  `-o`                                Set the output filename

  `-Wl,--gc-sections`                 Pass section garbage-collection
                                      option to the linker

  `-T riscv.ld`                       Use the specified linker script

  `-nostdlib`                         Do not automatically link standard
                                      system libraries

  `-O verilog`                        Generate Verilog-compatible memory
                                      output with `objcopy`

  `cat`                               Concatenate the startup and
                                      firmware memory images

  `hex8tohex32.py`                    Convert the HEX8 image to HEX32
                                      format

  `iverilog`                          Compile Verilog files for
                                      simulation
  -----------------------------------------------------------------------

### Checks to make when running the supplied script

-   The first compiler command in the original notes was typed as
    `riscv66-unknown-elf-gcc`; the later commands use
    `riscv64-unknown-elf-gcc`. This README uses the latter consistently.
    Verify the installed compiler executable name.
-   `chmod -x` removes executable permission. It does not add executable
    permission. It is retained above as supplied; confirm whether it was
    intentional in the working script.
-   `iverilog -o testbench` normally needs the actual Verilog source and
    testbench filenames. Add the filenames used in the lab after the
    command.
-   This script targets **RV32IM** using `-march=rv32im` and
    `-mabi=ilp32`. The `ld` and `sd` examples earlier in this README are
    RV64 double-word examples, not RV32IM instructions.

------------------------------------------------------------------------

# Overall Day 2 Learning Outcomes

After completing Day 2, the topics covered are:

1.  Meaning and purpose of ABI.
2.  Difference between API and ABI.
3.  RV32 and RV64 register widths and XLEN.
4.  The 32 integer registers and their ABI names.
5.  Special registers: `zero`, `ra`, `sp`, `gp`, and `tp`.
6.  Argument and return-value registers.
7.  Caller-saved and callee-saved conventions.
8.  Load, add, and store operations.
9.  I-type, R-type, and S-type instruction formats.
10. Opcode, `funct3`, `funct7`, `rd`, `rs1`, `rs2`, and immediate
    fields.
11. Converting a C loop into RISC-V assembly.
12. Calling an assembly function from C.
13. Compiling and linking RV32IM C and assembly sources.
14. Generating ELF and Verilog memory-image files.
15. Converting HEX8 data to HEX32 data.
16. Running a Verilog simulation using Icarus Verilog.

# Tools and Technologies

-   C Programming Language
-   RISC-V GNU Toolchain
-   RV32IM ISA
-   RISC-V Assembly
-   ABI calling conventions
-   Verilog HDL
-   Icarus Verilog (`iverilog`)
-   `objcopy`
-   Python 3
-   Linux shell scripting

------------------------------------------------------------------------

**Day 2 Complete -- Introduction to ABI and Basic Verification Flow**

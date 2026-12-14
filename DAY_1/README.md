# RISC-V -- Day 1

## Introduction to RISC-V ISA, GNU Compiler Toolchain and Integer Representation

This folder documents the first day of the RISC-V course: ISA
fundamentals, the GNU compiler toolchain, C compilation, disassembly,
Spike simulation, and 64-bit integer representation.

------------------------------------------------------------------------

# RV-DISK1 -- Introduction to RISC-V ISA and GNU Compiler Toolchain

## 1. Introduction to RISC-V

RISC-V is an open-standard Instruction Set Architecture (ISA) based on
Reduced Instruction Set Computer principles. An ISA defines the
instructions a processor can understand and execute.

### RV64I -- Base Integer Instruction Set

RV64I is the 64-bit base integer instruction set. It supports integer
arithmetic, logical operations, memory access, branching, and control
flow.

  Instruction   Purpose
  ------------- -------------------------
  `add`         Addition
  `sub`         Subtraction
  `addi`        Addition with immediate
  `and`         Bitwise AND
  `or`          Bitwise OR
  `xor`         Bitwise XOR
  `sll`         Shift left logical
  `srl`         Shift right logical
  `ld`          Load doubleword
  `sd`          Store doubleword
  `beq`         Branch if equal
  `bne`         Branch if not equal
  `jal`         Jump and link

Example:

``` asm
addi a0, zero, 10
addi a1, zero, 20
add  a2, a0, a1
```

Result: `a2 = 30`.

## 2. RV64M -- Multiply Extension

RV64M provides multiplication and division instructions.

  Instruction   Purpose
  ------------- ---------------------------------
  `mul`         Multiplication
  `mulh`        Signed multiplication high bits
  `div`         Signed division
  `divu`        Unsigned division
  `rem`         Signed remainder
  `remu`        Unsigned remainder

Example:

``` asm
mul a0, a1, a2
```

If `a1 = 10` and `a2 = 20`, the result is `a0 = 200`.

## 3. Floating-Point Extensions -- RV64F and RV64D

### RV64F -- Single Precision

-   Supports 32-bit floating-point numbers.
-   Uses IEEE-754 single-precision representation.

  Instruction   Purpose
  ------------- ---------------------------------
  `flw`         Load floating-point word
  `fsw`         Store floating-point word
  `fadd.s`      Single-precision addition
  `fsub.s`      Single-precision subtraction
  `fmul.s`      Single-precision multiplication
  `fdiv.s`      Single-precision division

Example: `fadd.s fa0, fa1, fa2` adds `fa1` and `fa2` and stores the
result in `fa0`.

### RV64D -- Double Precision

-   Supports 64-bit floating-point numbers.
-   Uses IEEE-754 double-precision representation.
-   Provides greater precision than single precision.

  Instruction   Purpose
  ------------- ---------------------------------
  `fld`         Load floating-point doubleword
  `fsd`         Store floating-point doubleword
  `fadd.d`      Double-precision addition
  `fsub.d`      Double-precision subtraction
  `fmul.d`      Double-precision multiplication
  `fdiv.d`      Double-precision division

Example: `fadd.d fa0, fa1, fa2` adds `fa1` and `fa2` and stores the
result in `fa0`.

## 4. Pseudo Instructions

Pseudo instructions are assembler-provided shortcuts translated into
actual RISC-V instructions before execution.

Example:

``` asm
mv a0, a1
```

Equivalent instruction:

``` asm
addi a0, a1, 0
```

Another example:

``` asm
li a0, 10
```

For this small immediate value, it can be translated into:

``` asm
addi a0, zero, 10
```

## 5. Application Binary Interface (ABI)

ABI defines conventions that allow software components to communicate.
It specifies register usage, function-call conventions, parameter
passing, return values, and stack management.

  Register   Purpose
  ---------- ------------------------
  `a0–a7`    Function arguments
  `a0–a1`    Function return values
  `sp`       Stack pointer
  `ra`       Return address
  `s0–s11`   Saved registers
  `t0–t6`    Temporary registers

Example:

``` asm
addi a0, zero, 5
addi a1, zero, 6
call add_func
```

Here, `a0` and `a1` contain the first and second arguments.

## 6. Memory Allocation and Stack Pointer

The stack is used during function execution for local variables, saved
registers, and function-related data. It generally grows toward lower
memory addresses. The `sp` register holds the stack pointer.

Allocate 32 bytes:

``` asm
addi sp, sp, -32
```

Release 32 bytes:

``` asm
addi sp, sp, 32
```

### Function Prologue

``` asm
addi sp, sp, -32
sd ra, 24(sp)
sd s0, 16(sp)
```

These instructions allocate stack space and save registers.

### Function Epilogue

``` asm
ld ra, 24(sp)
ld s0, 16(sp)
addi sp, sp, 32
ret
```

These instructions restore registers, release stack space, and return to
the caller.

## 7. Floating-Point Addition Example

C statements:

``` c
float x = 3.5;
float y = 2.5;
float z = x + y;
```

A corresponding assembly sequence may look like:

``` asm
flw     fs0, 0(sp)
flw     fs1, 4(sp)
fadd.s  fa5, fs0, fs1
fsw     fa5, 8(sp)
```

`flw` loads a floating-point value, `fadd.s` adds two single-precision
values, and `fsw` stores the result.

Result: `3.5 + 2.5 = 6.0`.

------------------------------------------------------------------------

# RV-DISK2 -- Labwork for RISC-V Software Toolchain

This section introduces the RISC-V software toolchain using a C program,
GCC compilation, disassembly, and Spike simulation.

## 1. C Program to Compute Sum from 1 to N

### Objective

Calculate the sum of the first N natural numbers using:

\[ Sum = `\frac{N(N+1)}{2}`{=tex} \]

### Source Code

``` c
#include <stdio.h>

int main() {
    int n;
    long long sum;

    printf("Enter a positive integer: ");
    scanf("%d", &n);

    // Formula to calculate sum of first n natural numbers
    sum = (long long)n * (n + 1) / 2;

    printf("Sum of numbers from 1 to %d is: %lld\n", n, sum);

    return 0;
}
```

### Explanation

1.  Accept a positive integer from the user.
2.  Calculate the sum using `N * (N + 1) / 2`.
3.  Store the result in a `long long` variable.
4.  Display the calculated sum.

Example input: `10`

Expected output: `Sum of numbers from 1 to 10 is: 55`

## 2. RISC-V GCC Compilation and Disassembly

### Objective

Compile the C program using the RISC-V GNU compiler and examine the
generated assembly instructions.

### Learning Points

-   Understand cross-compilation.
-   Observe how C statements are converted into RISC-V assembly.
-   Identify arithmetic and control-flow instructions.
-   Understand the relationship between C source code and assembly code.

Disassembly helps inspect the instructions generated by the compiler.

## 3. Spike Simulation and Debugging

### Objective

Execute the compiled RISC-V program using Spike, a RISC-V ISA simulator.

### Learning Points

-   Understand instruction execution.
-   Observe register values.
-   Examine memory operations.
-   Debug program execution.
-   Verify the program result.

Spike helps understand RISC-V instruction execution without requiring a
physical RISC-V processor.

------------------------------------------------------------------------

# RV-DISK3 -- Integer Number Representation

This section explores how 64-bit integers are represented using signed
and unsigned number systems.

## 1. 64-bit Number System for Unsigned Numbers

An unsigned 64-bit integer represents non-negative values.

Range:

\[ 0 `\text{ to }`{=tex} 2\^{64}-1 \]

Maximum value: `18446744073709551615`

### C Program -- Highest Unsigned 64-bit Number

``` c
#include <stdio.h>
#include <math.h>

int main() {
    unsigned long long int max =
        (unsigned long long int)(pow(2,64) - 1);

    printf("highest number represented by unsigned long long int is %llu\n", max);

    return 0;
}
```

## 2. 64-bit Number System for Signed Numbers

A signed 64-bit integer uses two's complement representation.

Range:

\[ -2\^{63} `\text{ to }`{=tex} 2\^{63}-1 \]

Maximum value: `9223372036854775807`

Minimum value: `-9223372036854775808`

### C Program -- Highest and Lowest Signed 64-bit Numbers

``` c
#include <stdio.h>
#include <math.h>

int main() {
    long long int max = (int)(pow(2,63) - 1);
    long long int min = (int)(pow(2,63) * -1);

    printf("highest number represented by long long int is %lld\n", max);
    printf("lowest number represented by long long int is %lld\n", min);

    return 0;
}
```

**Note:** These are the supplied lab code examples. For reliable
boundary-value testing, use the exact integer limits from `<limits.h>`
(`ULLONG_MAX`, `LLONG_MAX`, and `LLONG_MIN`) rather than calculating
64-bit limits using floating-point `pow()` and narrowing casts.

## 3. Lab for Signed and Unsigned Numbers

### Objective

Understand the differences between signed and unsigned 64-bit integer
representations.

### Key Learning Points

-   Understand 64-bit binary representation.
-   Identify signed and unsigned integer ranges.
-   Understand the role of the most significant bit.
-   Explore two's complement representation.
-   Observe how C programs handle integer data types.

------------------------------------------------------------------------

# Overall Learning Outcomes

After completing Day 1, the following concepts are covered:

-   Introduction to RISC-V ISA.
-   RV64I, RV64M, RV64F, and RV64D extensions.
-   RISC-V pseudo instructions.
-   Application Binary Interface (ABI).
-   Register conventions and stack management.
-   Floating-point operations.
-   C program compilation using RISC-V GCC.
-   Assembly generation and disassembly.
-   Spike simulation and debugging.
-   Signed and unsigned 64-bit integer representation.

# Tools and Technologies

-   C Programming Language
-   RISC-V GNU Compiler Toolchain
-   RISC-V Assembly
-   Spike RISC-V ISA Simulator
-   GNU Disassembler
-   Linux Environment

------------------------------------------------------------------------

# Screenshots and Terminal Outputs

Screenshots of compilation, disassembly, Spike execution, and integer
representation experiments will be added here.

### RV-DISK1 -- RISC-V ISA

```{=html}
<!-- Add RV-DISK1 screenshots here -->
```
### RV-DISK2 -- C Program and Toolchain

```{=html}
<!-- Add C program output screenshot here -->
```
```{=html}
<!-- Add GCC compilation and disassembly screenshot here -->
```
```{=html}
<!-- Add Spike simulation and debugging screenshot here -->
```
### RV-DISK3 -- Integer Representation

```{=html}
<!-- Add unsigned 64-bit output screenshot here -->
```
```{=html}
<!-- Add signed 64-bit output screenshot here -->
```

------------------------------------------------------------------------

**Day 1 Complete -- RISC-V ISA, Software Toolchain and Integer
Representation**

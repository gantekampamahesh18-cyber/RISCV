# RISC-V MYTH Workshop: Day 3

## Digital Logic with TL-Verilog in Makerchip IDE

A detailed study guide and laboratory notebook for **Day 3**, based on the supplied `RV_Day_3.docx`. This README follows the document's lesson order and includes **all 40 original diagrams and Makerchip screenshots** extracted from that document. It expands the slide captions into explanations, hardware intuition, code examples, expected behavior, and common debugging points.

> **Scope:** This day introduces the digital-logic foundations used later to build a RISC-V CPU. It is not yet a complete CPU implementation. The code examples below are explanatory, compact TL-Verilog examples; where full testbenches or external libraries are needed, use the Makerchip starter template and the workshop materials.

**Original workshop repository:** [stevehoover/RISC-V_MYTH_Workshop](https://github.com/stevehoover/RISC-V_MYTH_Workshop)  
**Online environment:** [Makerchip](https://makerchip.com/)

## Contents

1. [Learning objectives and setup](#1-learning-objectives-and-setup)
2. [SK1: Logic gates, MUX and combinational logic](#2-sk1-logic-gates-mux-and-combinational-logic)
3. [SK2: Sequential logic, counters and sequential calculator](#3-sk2-sequential-logic-counters-and-sequential-calculator)
4. [SK3: Pipelining, timing, retiming and 2-cycle calculator](#4-sk3-pipelining-timing-retiming-and-2-cycle-calculator)
5. [SK4: Validity, valid-when conditions and memory](#5-sk4-validity-valid-when-conditions-and-memory)
6. [Key TL-Verilog syntax](#6-key-tl-verilog-syntax)
7. [Lab execution and debugging](#7-lab-execution-and-debugging)
8. [Takeaways](#8-takeaways)
9. [Image inventory and sources](#9-image-inventory-and-sources)

---

## 1. Learning objectives and setup

At the end of Day 3, the learner should be able to:

- Express basic Boolean functions using gates and operators.
- Build combinational blocks such as a MUX, vectors, adders and a four-function calculator.
- Explain why a combinational circuit has **no state**, while a sequential circuit stores information between clock cycles.
- Use a clock, reset and feedback to create a counter, Fibonacci generator and sequential calculator.
- Place operations in named TL-Verilog pipeline stages, understanding how later stages receive earlier-stage values.
- Explain why retiming can improve timing while retaining intended function and aligning signals correctly.
- Identify valid versus invalid pipeline transactions and use `when` scopes to reduce unnecessary work.
- Add a single-value memory with **STORE** and **RECALL** operations to the calculator.

### Makerchip and TL-Verilog

**Makerchip** is a browser-based environment for editing, compiling, visualizing and debugging TL-Verilog designs. Its useful views include the source editor, compilation log, waveform and generated diagram. **TL-Verilog (transaction-level Verilog)** expresses logic in a pipeline-oriented way: scope, stage, validity and timing are part of the source.

A common Makerchip starter file is:

```tl-verilog
\m4_TLV_version 1d: tl-x.org
\SV
   m4_makerchip_module
\TLV
   // Place TL-Verilog logic here.
   *passed = *cyc_cnt > 40;
   *failed = 1'b0;
\SV
   endmodule
```

- `\SV` enters conventional SystemVerilog context; `\TLV` enters TL-Verilog context.
- `m4_makerchip_module` provides standard Makerchip simulation plumbing in the corresponding M4-enabled template.
- `*passed` and `*failed` are simulation-completion indicators in this starter convention, **not calculator outputs**.
- Use consistent indentation, ideally **three spaces per nested level** rather than tabs, as shown in the workshop.
- In code blocks below, `$rand1`, `$rand2`, etc. indicate random-stimulus values supplied by the Makerchip shell/template.

---

## 2. SK1: Logic gates, MUX and combinational logic

### 2.1 RV_D3SK1_L1: Introduction to logic gates

Logic gates are small hardware blocks that operate on binary signals (`0` and `1`). Their outputs are determined by the current inputs. A circuit built only from such gates is *combinational*: it has no memory of an earlier input.

| Gate | Expression | Meaning |
| --- | --- | --- |
| NOT | `~a` | Inverts input: `0 -> 1`, `1 -> 0` |
| AND | `a & b` | High only when both inputs are high |
| OR | `a \| b` | High when either input is high |
| XOR | `a ^ b` | High when inputs differ |
| NAND | `~(a & b)` | Inverse of AND |
| NOR | `~(a \| b)` | Inverse of OR |
| XNOR | `~(a ^ b)` | High when inputs match |

**Boolean operator diagram from the document:**

![Boolean operators: truth functions and schematic symbols](day3_images/figure_01.png)

Important distinction: bitwise operators (`&`, `|`, `^`, `~`) work bit by bit on vectors, while logical operators (`&&`, `||`, `!`) treat whole expressions as Boolean conditions. For a one-bit input they can look similar, but their behavior differs for wider signals.

**Logic-gates lab:**

```tl-verilog
$out_and = $a & $b;
$out_or  = $a | $b;
$out_not = ~$a;
$out_xor = $a ^ $b;
```

Check each output using the possible combinations of `$a` and `$b`; compare with the gate truth table.

### 2.2 RV_D3SK1_L2: Basic MUX implementation and Makerchip introduction

A **multiplexer (MUX)** selects one of several inputs and forwards it to a single output. A 2-to-1 MUX has inputs `in1` and `in2`, a select signal `sel`, and output `out`.

```tl-verilog
$out = $sel ? $in1 : $in2;
```

`sel = 1` selects `in1`; `sel = 0` selects `in2`. The `?:` expression is called the **ternary operator**. The equivalent gate-level structure uses NOT, AND and OR.

![2-to-1 MUX and equivalent logic gates](day3_images/figure_02.png)

**Chained ternary selectors** can choose between more than two inputs. The tests are evaluated in priority order:

```tl-verilog
$out[7:0] = $sel[1:0] == 2'b00 ? $a[7:0] :
            $sel[1:0] == 2'b01 ? $b[7:0] :
            $sel[1:0] == 2'b10 ? $c[7:0] :
                                    $d[7:0];
```

For this exact example the options are mutually exclusive. In a more general priority chain, the first true condition wins.

![Chaining the ternary operator to select among four inputs](day3_images/figure_03.png)

### 2.3 RV_D3SK1_L3: Labs for combinational logic

#### Lab A: Pythagoras theorem

For a right-angled triangle, `c = sqrt(a² + b²)`. In hardware, implement this as two squaring operations, followed by addition and square root. The useful lesson is the **dataflow**: independent components produce intermediate values that feed later logic.

```tl-verilog
$aa[31:0] = $a * $a;
$bb[31:0] = $b * $b;
$cc_sq[31:0] = $aa + $bb;
```

The square-root operation requires an implementation appropriate to the tool and chosen numeric format. The slide's Makerchip circuit visualizes the full Pythagoras datapath; the short example above deliberately stops before square root to keep the arithmetic example portable.

![Pythagoras theorem implemented in the Makerchip datapath](day3_images/figure_04.png)

#### Lab B: Basic logic gates in Makerchip

Write one expression per gate; compile and inspect the waveform. The horizontal axis of the waveform is simulation time; each track shows a signal's sampled value. For example, AND is high only where both source tracks are high.

![Makerchip logic-gates code and waveform](day3_images/figure_05.png)

#### Lab C: Vectors

A **vector** is a group of bits treated as one signal. For example, `[7:0]` represents an eight-bit signal, with bit 7 at the left and bit 0 at the right. Vectors allow the same bitwise operation to be performed in parallel across multiple bits.

```tl-verilog
$a[7:0] = $rand1[7:0];
$b[7:0] = $rand2[7:0];
$out[7:0] = $a ^ $b;
```

Make sure the input and output widths match the intended operation. Truncation can occur when a wider result is assigned to a smaller vector.

![Vectors in the Makerchip editor and waveform](day3_images/figure_06.png)

#### Lab D: Vector MUX

The MUX expression is essentially unchanged for vectors: instead of choosing one bit, the select chooses an entire eight-bit value.

```tl-verilog
$out[7:0] = $sel ? $in1[7:0] : $in2[7:0];
```

![Vector MUX lab illustration](day3_images/figure_07.png)

#### Lab E: Half adder and full adder

A **half adder** adds two bits, producing a sum and a carry:

- `sum = a XOR b`
- `carry = a AND b`

A **full adder** additionally accepts a carry-in `cin`:

- `sum = a XOR b XOR cin`
- `carry = (a AND b) OR (cin AND (a XOR b))`

```tl-verilog
$ha_sum   = $a ^ $b;
$ha_carry = $a & $b;
$fa_sum   = $a ^ $b ^ $cin;
$fa_carry = ($a & $b) | ($cin & ($a ^ $b));
```

Full adders are building blocks for multi-bit arithmetic units. Adding two n-bit numbers often requires n+1 bits to retain the final carry-out.

![Half-adder and full-adder Makerchip waveforms](day3_images/figure_08.png)

#### Lab F: Combinational calculator

This is the main SK1 circuit. It receives two operands and a 2-bit operation code. Four arithmetic units can be thought of as computing in parallel; an output MUX selects the desired result.

| `op` | Operation | Formula |
| --- | --- | --- |
| `00` | Add | `val1 + val2` |
| `01` | Subtract | `val1 - val2` |
| `10` | Multiply | `val1 * val2` |
| `11` | Divide | `val1 / val2` |

![Combinational calculator task and schematic](day3_images/figure_09.png)

**Example calculator logic** (place inside the `\TLV` section of the starter template):

```tl-verilog
$val1[31:0] = $rand1[3:0];
$val2[31:0] = $rand2[3:0];
$op[1:0]   = $rand3[1:0];
$sum[31:0]  = $val1 + $val2;
$diff[31:0] = $val1 - $val2;
$prod[31:0] = $val1 * $val2;
$quot[31:0] = ($val2 != 0) ? ($val1 / $val2) : 32'b0;
$out[31:0] = ($op == 2'b00) ? $sum :
             ($op == 2'b01) ? $diff :
             ($op == 2'b10) ? $prod : $quot;
```

**Important details:** division by zero is handled explicitly here by returning zero; otherwise it can result in an undefined or tool-specific numeric result. Subtraction is modulo 2³² for an unsigned 32-bit value, so a negative mathematical answer appears as a large unsigned binary value. The calculator has *no feedback* yet, so it does not remember earlier results.

![Combinational calculator: Makerchip code and waveform](day3_images/figure_10.png)

![Combinational calculator: Makerchip generated circuit](day3_images/figure_11.png)

---

## 3. SK2: Sequential logic, counters and sequential calculator

### 3.1 RV_D3SK2_L1: Sequential logic and counter lab

A **sequential circuit** combines combinational functions with elements that store earlier values. A register or D flip-flop samples its input on an active clock edge and then exposes the stored value at its output. That output can feed into the next cycle's computation, and a reset can establish a known initial state.

Key terminology:

- **Clock:** recurring timing signal that determines when registers update.
- **Current state:** the values presently stored in registers.
- **Next state:** the values computed to be stored at the next active edge.
- **Reset:** operation that initializes state, commonly to zero.
- **Feedback:** a connection that uses a prior result in computing a new result.

![Clock, D flip-flop and reset concept](day3_images/figure_12.png)

#### Fibonacci generator

The Fibonacci sequence is `1, 1, 2, 3, 5, 8, 13, ...`. Each new element is the sum of the previous two. This demonstrates sequential feedback: at least two prior time positions must be referenced to compute the next value.

In TL-Verilog, `>>1$number` means the value from one cycle earlier; `>>2$number` from two cycles earlier. A compact workshop-style expression is:

```tl-verilog
$reset = *reset;
$num[31:0] = $reset ? 32'd1 : (>>1$num + >>2$num);
```

This illustrates the recurrence but the precise first two values depend on reset/initialization and startup behavior. Check the initial waveform instead of assuming the sequence starts at a particular cycle.

![Fibonacci feedback diagram](day3_images/figure_13.png)

![Fibonacci series in Makerchip waveform](day3_images/figure_14.png)

#### Free-running counter

A free-running counter advances on every clock edge after reset. It works by adding 1 to its previous value:

```tl-verilog
$reset = *reset;
$cnt[31:0] = $reset ? 32'b0 : (>>1$cnt + 32'd1);
```

- If reset is asserted, the counter becomes zero.
- Otherwise, it becomes the previous count plus one.
- Because it is 32 bits wide, it eventually wraps modulo 2³².

![Counter circuit and sample Fibonacci comparison](day3_images/figure_15.png)

![Free-running counter in Makerchip](day3_images/figure_16.png)

### 3.2 RV_D3SK2_L2: Sequential calculator lab

The combinational calculator always uses two new operands. A **sequential calculator** instead remembers its most recent output and supplies that as the first operand for the next operation. This gives it the behavior of a simple desk calculator: each new operation can build on the result of the preceding operation.

**Verilog number notation:** `16'hF0` means a 16-bit hexadecimal value, `5'b00101` means five binary bits, and `32'd10` means a 32-bit decimal value. Bit width matters for arithmetic and signed interpretation.

![Verilog numeric literal syntax reference](day3_images/figure_17.png)

**Core change:**

```tl-verilog
$val1[31:0] = >>1$out;
```

A sequential calculator can use the same four arithmetic expressions as the combinational version, then set the output with a reset path:

```tl-verilog
$reset = *reset;
$val1[31:0] = >>1$out;
$val2[31:0] = $rand2[3:0];
$op[1:0]   = $rand3[1:0];
$sum[31:0]  = $val1 + $val2;
$diff[31:0] = $val1 - $val2;
$prod[31:0] = $val1 * $val2;
$quot[31:0] = ($val2 != 0) ? $val1 / $val2 : 32'b0;
$out[31:0] = $reset ? 32'b0 :
             ($op == 2'b00) ? $sum :
             ($op == 2'b01) ? $diff :
             ($op == 2'b10) ? $prod : $quot;
```

**Walkthrough:** after reset, `out = 0`; if the next operation is add with operand 4, the output is 4; an add with 3 next produces 7. Feedback retains the calculation history, but only through the current result, not through a list of previous calculations.

![Sequential calculator block diagram](day3_images/figure_18.png)

![Sequential calculator compiled circuit in Makerchip](day3_images/figure_19.png)

![Sequential calculator output waveform](day3_images/figure_20.png)

---

## 4. SK3: Pipelining, timing, retiming and 2-cycle calculator

### 4.1 RV_D3SK3_L1: Pipelined logic and retiming

Long combinational paths take time for signals to propagate. **Pipelining** divides work among stages separated by registers. Different input transactions can occupy different stages at the same time, so after the pipeline fills, throughput may increase even though a single calculation takes multiple stages to complete.

For the Pythagoras datapath, one conceptual organization is:

1. Stage 1 squares both input lengths.
2. Stage 2 adds the squared values.
3. Stage 3 computes the square root.

![Pythagoras as a simple three-stage pipeline](day3_images/figure_21.png)

In TL-Verilog, the stage identifiers `@1`, `@2`, `@3` describe **where** the logic occurs in time. Signals referenced from earlier stages are made available across the necessary stage boundaries. Pipeline registers and alignment are inferred from the timing relationships.

![Timing-abstract pipeline and inferred registers](day3_images/figure_22.png)

**Illustrative TL-Verilog stage placement:**

```tl-verilog
|calc
   @1
      $aa_sq[31:0] = $aa * $aa;
      $bb_sq[31:0] = $bb * $bb;
   @2
      $cc_sq[31:0] = $aa_sq + $bb_sq;
   @3
      // Next: square-root implementation for $cc_sq.
```

![TL-Verilog representation of a staged Pythagoras datapath](day3_images/figure_23.png)

#### Retiming

**Retiming** moves computations between stages, potentially redistributing combinational delay. The overall meaning of a properly retimed design is preserved if data is still aligned and interface latency is handled appropriately. Retiming is not simply changing `@` numbers at random: all dependent signals, feedback paths and consumers need consistent timing.

![Retiming comparison diagram](day3_images/figure_24.png)

### 4.2 RV_D3SK3_L2: Pipeline advantages and platform demo

The main benefits of pipelining are:

- **Shorter logic per stage:** easier to meet a chosen clock timing target.
- **Overlapped work:** several calculations can be in progress in separate stages.
- **Organized timing:** stage names help express where data is produced and used.
- **Easier visualization:** Makerchip shows how signals move through stages.

Tradeoffs include more pipeline registers, added latency, possible power/area costs and more complicated control when stages contain invalid transactions or stall. Compare source, diagram and waveform while moving expressions across stages.

### 4.3 RV_D3SK3_L3: Error conditions within the computation pipeline

The workshop also looks at common TL-Verilog syntax mistakes and signal-name conventions. In TL-Verilog, the prefix helps distinguish signal categories, and indentation/scope determine where a signal is declared or used.

Practical checks:

1. Confirm the TLV header and `\TLV` / `\SV` regions are correct.
2. Check spelling, punctuation, operator spelling and matching parentheses.
3. Confirm every signal is defined in a suitable scope.
4. Check width consistency (`[31:0]` versus `[1:0]`) and signed versus unsigned arithmetic.
5. For pipelines, ensure producer stage, consumer stage and feedback delays line up.
6. Read the **first relevant error** in the Makerchip log; later errors can be consequences of that mistake.

![TL-Verilog identifiers, prefixes and naming conventions](day3_images/figure_25.png)

![Additional TL-Verilog identifier and pipeline syntax reference](day3_images/figure_26.png)

![Makerchip example of pipeline conditions or compilation diagnostics](day3_images/figure_27.png)

### 4.4 RV_D3SK3_L4: Lab on 2-cycle calculator

This lab builds on the sequential calculator but splits the computation across two stages: arithmetic at `@1` and output selection at `@2`. Because the output is two cycles downstream of the input stage, **feedback changes from `>>1$out` to `>>2$out`**.

Conceptually:

- At `@1`, receive inputs and calculate addition, subtraction, multiplication and division candidates.
- At `@2`, select one result for `$out`.
- The feedback path supplies the output from two cycles earlier to the next calculation.
- A one-bit phase signal can distinguish the alternating cycles in which results are meaningful.

**Core staged excerpt** (the full lab uses the surrounding Makerchip template):

```tl-verilog
|calc
   @1
      $reset = *reset;
      $phase = $reset ? 1'b0 : ~>>1$phase;
      $val1[31:0] = >>2$out;
      $val2[31:0] = $rand2[3:0];
      $op[1:0] = $rand3[1:0];
      $sum[31:0]  = $val1 + $val2;
      $diff[31:0] = $val1 - $val2;
      $prod[31:0] = $val1 * $val2;
      $quot[31:0] = ($val2 != 0) ? $val1 / $val2 : 32'b0;
   @2
      $out[31:0] = ($reset || !$phase) ? 32'b0 :
                   ($op == 2'b00) ? $sum :
                   ($op == 2'b01) ? $diff :
                   ($op == 2'b10) ? $prod : $quot;
```

`$phase` is a one-bit toggling counter. The expression above demonstrates the design concept; the exact first valid cycle must be confirmed against reset timing in the actual Makerchip simulation.

![Two-cycle calculator overview and stage arrangement](day3_images/figure_28.png)

![Two-cycle calculator development screenshot 1](day3_images/figure_29.png)

![Two-cycle calculator development screenshot 2](day3_images/figure_30.png)

![Two-cycle calculator development screenshot 3](day3_images/figure_31.png)

![Two-stage calculator output and pipeline view](day3_images/figure_32.png)

---

## 5. SK4: Validity, valid-when conditions and memory

### 5.1 RV_D3SK4_L1: Introduction to validity and its advantages

In a basic digital pipeline, a signal can take on a numeric value even when that value **should not be interpreted as a real transaction**. A *validity bit* provides this distinction:

- `valid = 1`: the pipeline value represents meaningful work.
- `valid = 0`: the pipeline value is not meaningful and must not be consumed as a genuine result.

Validity is important in pipelines that process only some cycles, wait for a transaction, or have startup/reset bubbles. Without validity, a designer may be tempted to force every inactive output to zero. With validity, a meaningless numerical pattern on an invalid cycle is acceptable, provided no consumer treats it as meaningful.

![Validity concept and its benefit in a pipeline](day3_images/figure_33.png)

![Workshop illustration of the valid signal](day3_images/figure_34.png)

### 5.2 RV_D3SK4_L2: Validity and the `when` condition

TL-Verilog represents conditionally valid transactions with a **when scope**:

```tl-verilog
?$valid
   @1
      $result[31:0] = $a + $b;
```

Here `?$valid` means the enclosed operations are relevant only when the condition is true. A valid-when scope is not the same as blindly replacing every invalid output with zero. Rather, validity information accompanies the data and tells downstream logic whether the data matters.

For sequential circuits, resetting state is special: reset must work even when the ordinary transaction-valid signal is false. That is why the calculator commonly computes:

```tl-verilog
$valid_or_reset = $valid || $reset;
```

and uses `?$valid_or_reset` where state initialization must not be gated away.

### 5.3 RV_D3SK4_L3: Lab to compute total distance

The **total-distance** exercise introduces stateful accumulation together with validity. Each valid movement or distance sample is added to the previously registered total; invalid samples do not change it.

**Illustrative behavior:**

```tl-verilog
$total[31:0] = $reset ? 32'b0 :
               $valid ? (>>1$total + $distance) : >>1$total;
```

For example, if distance inputs are 3, 5 and 4 and the middle sample is invalid, the running total changes `0 -> 3 -> 3 -> 7` rather than `0 -> 3 -> 8 -> 12`. This small example explains the purpose of validity; it is **not** claimed to be a verbatim transcription of the slide's code.

### 5.4 RV_D3SK4_L4: 2-cycle calculator with validity

This lab replaces the previous calculator's explicit “inactive output equals zero” rule with an explicit validity condition. The design uses a counter or phase generator to declare alternating transactions valid, and combines that validity with reset so the state can be initialized safely.

**Essential TL-Verilog pattern:**

```tl-verilog
|calc
   @1
      $reset = *reset;
      $cnt = $reset ? 1'b0 : ~>>1$cnt;
      $valid = $cnt;
      $valid_or_reset = $valid || $reset;
   ?$valid_or_reset
      @1
         $val1[31:0] = >>2$out;
         $val2[31:0] = $rand2[3:0];
         $op[1:0] = $rand3[1:0];
         $sum[31:0]  = $val1 + $val2;
         $diff[31:0] = $val1 - $val2;
         $prod[31:0] = $val1 * $val2;
         $quot[31:0] = ($val2 != 0) ? $val1 / $val2 : 32'b0;
      @2
         $out[31:0] = $reset ? 32'b0 :
                      ($op == 2'b00) ? $sum :
                      ($op == 2'b01) ? $diff :
                      ($op == 2'b10) ? $prod : $quot;
```

**Signals to inspect in the waveform:** `reset`, `cnt`, `valid`, `valid_or_reset`, `op`, `val1`, `val2`, `out`. During an invalid transaction the output value need not have a defined application meaning. Use the valid indication, with appropriate stage alignment, when deciding whether to read it.

![Validity-enabled two-cycle calculator screenshot 1](day3_images/figure_35.png)

![Validity-enabled two-cycle calculator screenshot 2](day3_images/figure_36.png)

![Validity-enabled two-cycle calculator screenshot 3](day3_images/figure_37.png)

### 5.5 RV_D3SK4_L5: Calculator single-value memory lab

The final Day 3 lab adds **one stored 32-bit word**. This upgrades the calculator from an arithmetic feedback circuit to a design with an additional explicit state element. The operation selector now uses three bits because there are six named operations.

| 3-bit `op` | Operation | Intended behavior |
| --- | --- | --- |
| `000` | ADD | Return `val1 + val2` |
| `001` | SUB | Return `val1 - val2` |
| `010` | MUL | Return `val1 * val2` |
| `011` | DIV | Return `val1 / val2` where allowed |
| `100` | RECALL | Load previously stored memory value into calculator result |
| `101` | MEM / STORE | Store the relevant current calculator value in memory |
| `110`, `111` | Other / unused | Must be defined according to implementation |

The memory has an **update mux**: on reset, clear state; on a store operation, capture data; otherwise retain existing memory. A feedback reference such as `>>2$mem` allows memory to circulate across a two-cycle design. A recall operation routes memory to the calculator output, from which it can participate in later arithmetic.

**Conceptual memory logic** (assumes calculator output and memory are aligned to a two-cycle cadence):

```tl-verilog
$op[2:0] = $rand3[2:0];
// In the relevant pipeline stage:
$mem[31:0] = $reset ? 32'b0 :
             ($op == 3'b101) ? $val1 : >>2$mem;
$out[31:0] = $reset ? 32'b0 :
             ($op == 3'b000) ? $sum :
             ($op == 3'b001) ? $diff :
             ($op == 3'b010) ? $prod :
             ($op == 3'b011) ? $quot :
             ($op == 3'b100) ? >>2$mem :
                                 $val1;
```

**What to verify:** (1) reset clears memory; (2) arithmetic changes the calculator result; (3) STORE saves the selected result; (4) non-STORE cycles keep the saved word; (5) RECALL returns the same saved word; and (6) validity, feedback delay and memory state are synchronized. This is a teaching excerpt; complete placement and startup behavior should be checked against the workshop implementation.

![Single-value memory calculator circuit](day3_images/figure_38.png)

![Memory calculator simulation screenshot 1](day3_images/figure_39.png)

![Memory calculator simulation screenshot 2](day3_images/figure_40.png)

---

## 6. Key TL-Verilog syntax

| Syntax | Meaning | Example |
| --- | --- | --- |
| `$name` | TLV signal | `$sum`, `$out` |
| `[31:0]` | 32-bit vector range | `$out[31:0]` |
| `|calc` | Pipeline scope | `|calc` |
| `@1`, `@2` | Pipeline stages | `@2` output selection |
| `>>1$signal` | Signal from one cycle earlier | `>>1$cnt` |
| `>>2$signal` | Signal from two cycles earlier | `>>2$out` |
| `?$valid` | Conditioned/when scope | `?$valid` |
| `?:` | Ternary select | `$sel ? $a : $b` |
| `*reset` | External/shell reset in workshop examples | `$reset = *reset;` |
| `2'b10` | Two-bit binary constant | Operation code 2 |
| `32'd1` | 32-bit decimal constant | Increment by one |

### Critical concepts to remember

1. **Combinational vs sequential:** the first depends only on present inputs; the second also depends on stored previous values.
2. **Latency vs throughput:** latency is the elapsed cycles for a transaction; throughput is the rate at which completed transactions can emerge.
3. **Feedback delay:** `>>1` and `>>2` are not interchangeable; choose the delay that matches the stage distance and state update cadence.
4. **Validity:** a value can exist in a waveform without being meaningful to the application.
5. **Reset:** an initial state must be reachable even if a validity gate would otherwise suppress the activity.
6. **Memory:** a state element must either update intentionally or retain its previous value, not accidentally change on every cycle.

---

## 7. Lab execution and debugging

### General Makerchip workflow

1. Open Makerchip and start from a working TL-Verilog/M4 starter template.
2. Enter the code in the `\TLV` region, keeping the module scaffolding intact.
3. Compile/run the design and read the log for syntax or width errors.
4. View the generated circuit diagram to identify signal connections and stages.
5. Plot critical signals in the waveform, particularly reset, counter, operation select, result and validity.
6. Verify input-to-output timing. In pipeline labs, compare values across stage boundaries.
7. Save the project or copy the tested source into its own `.tlv` file.

### Suggested test checklist

- **Gates:** all input combinations match Boolean truth tables.
- **MUX:** output matches selected input for each selection value.
- **Adder:** sum and carry change correctly, including carry-in.
- **Combinational calculator:** all four `op` values work; divide-by-zero behavior is defined.
- **Counter:** reset produces zero, otherwise increments one per cycle.
- **Fibonacci:** values match the required recurrence after initialization.
- **Sequential calculator:** next calculation uses preceding `out` value.
- **Pipeline:** producer and consumer signals are aligned stage by stage.
- **2-cycle calculator:** feedback and meaningful output cycles match the two-cycle cadence.
- **Validity:** meaningful outputs are read only when valid; reset still initializes state.
- **Memory:** STORE saves the value, RECALL reads it, and ordinary cycles retain it.

### Frequent mistakes

| Symptom | Likely explanation | First check |
| --- | --- | --- |
| Compile fails near nested stage | Indentation/scope is incorrect | Align `|calc`, `@N` and `?$valid` scopes |
| Output always zero | Reset remains active or valid is suppressed | Inspect `reset`, `valid`, phase |
| Result changes at wrong cycle | Producer/consumer stage timing mismatch | Compare `@1`, `@2`, `>>1`, `>>2` |
| Huge positive number after subtraction | Unsigned wraparound | Signedness and vector width |
| Wrong division result | Integer arithmetic or zero denominator | Operand types and divisor zero check |
| Memory value changes unexpectedly | Retain path missing or STORE control misaligned | `mem` update MUX and feedback |
| Waveform has numeric values on invalid cycles | Invalid data is intentionally not meaningful | gate observation by correct validity bit |

---

## 8. Takeaways

Day 3 progresses from individual Boolean gates to a stateful, validity-aware pipeline. The important progression is:

1. **Logic gates** produce simple Boolean functions.
2. **MUXes and vectors** make larger combinational datapaths possible.
3. **Adders and calculators** combine arithmetic functions and selection logic.
4. **Sequential logic** introduces registers, reset and feedback.
5. **Pipelining** partitions computations into time stages.
6. **Retiming** rearranges stages to improve the timing structure.
7. **Validity** distinguishes useful transactions from inactive/bubble cycles.
8. **Single-value memory** demonstrates explicit state update, hold and recall.

Together, these ideas prepare the learner for later RISC-V datapath and pipeline work: an actual processor needs combinational execution hardware, stateful registers, timing boundaries, control/valid indicators and storage.

---


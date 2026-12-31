# 4-Bit Microprocessor Design & Automated Verification

A modular 4-bit accumulator-based microprocessor designed in **Verilog HDL**, verified with a self-checking **SystemVerilog** testbench, and automated via a **Python** regression and log-triage script using the **Xilinx Vivado CLI** (`xvlog`, `xelab`, `xsim`).

---

## Architecture Overview
The design follows the **RTL Datapath / Control Unit partitioning** methodology (Mano & Ciletti, Chapter 8):
* **Control Unit (`rtl/control_unit.v`):** 4-state synchronous FSM (`FETCH` → `DECODE` → `EXECUTE` → `HALTED`) with synchronous active-high reset and zero inferred latches.
* **Datapath (`rtl/cpu_top.v`, `rtl/alu.v`, `rtl/instr_mem.v`):** 4-bit Program Counter (`PC`), 16×8-bit Instruction ROM, 4-bit combinational ALU (`PASS_B`, `ADD`, `SUB`, `AND`, `OR`), 4-bit Accumulator (`ACC`), and Zero/Carry status flags.

![Architecture Diagram](docs/block_diagram.png)

### 8-Bit Instruction Set Architecture (ISA)
Format: `[7:4]` = 4-bit Opcode | `[3:0]` = 4-bit Immediate / Target Address

| Opcode | Mnemonic | Operation |
| :--- | :--- | :--- |
| `4'b0000` | `NOP` | No operation |
| `4'b0001` | `LOAD imm` | `ACC <= imm` |
| `4'b0010` | `ADD imm` | `ACC <= ACC + imm` (updates Z, C) |
| `4'b0011` | `SUB imm` | `ACC <= ACC - imm` (updates Z, C) |
| `4'b0100` | `AND imm` | `ACC <= ACC & imm` (updates Z) |
| `4'b0101` | `OR imm` | `ACC <= ACC \| imm` (updates Z) |
| `4'b0110` | `JMP addr` | `PC <= addr` |
| `4'b0111` | `JZ addr` | If `Zero == 1`, `PC <= addr` |
| `4'b1111` | `HALT` | Freeze `PC` and enter `HALTED` state |

---

## Verification & Automation Flow

### 1. Vivado RTL Elaboration
Elaborated in Xilinx Vivado with **0 errors** and **0 latch warnings**, confirming clean synchronous register inference (`RTL_REG_SYNC`) across the datapath.

![Elaborated Schematic](docs/schematic.svg)

### 2. Self-Checking SystemVerilog Testbench (`tb/tb_cpu.sv`)
* Verifies synchronous reset behavior (`PC=0, ACC=0, HALTED=0`).
* Executes a directed test program exercising arithmetic (`LOAD`, `ADD`, `SUB`), Zero-flag generation, and conditional branching (`JZ`) over a trap instruction (`Addr 4`).
* Implements a 100-cycle `fork...join_any` watchdog timer to catch hang conditions and compares final register states against golden reference values.

![Simulation Waveform](docs/waveform.png)

### 3. Python CLI Regression & Log Triage (`scripts/run_regression.py`)
Automates `xvlog` → `xelab` → `xsim` in batch mode and parses `sim/sim.log` via regex to extract `[PASS]`, `[FAIL]`, and `ERROR:` signatures, returning a CI-friendly exit code.

![Regression Summary](docs/regression_output.png)

---

## How to Run
1. Load Xilinx Vivado CLI tools into your terminal:
   ```cmd
   call <VIVADO_PATH>\settings64.bat
2. Run the automated regression script:
   ```cmd
   python scripts/run_regression.py
## Reference
## M. M. Mano and M. D. Ciletti, Digital Design: With an Introduction to the Verilog HDL, 5th ed. Upper Saddle River, NJ, USA: Pearson, 2013. (RTL Datapath/Control ## Unit partitioning and ASMD design methodology, Chapter 8).

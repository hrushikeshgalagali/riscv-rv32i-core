# RV32I single-cycle processor | RTL design and verification

[![Verification](https://github.com/hrushikeshgalagali/riscv-rv32i-core/actions/workflows/ci.yml/badge.svg)](https://github.com/hrushikeshgalagali/riscv-rv32i-core/actions/workflows/ci.yml)

Original AI-assisted educational SystemVerilog implementation of a 32-bit RISC-V integer core. Designed to study instruction decoding, register files, datapath/control design, immediate encoding, branches, load/store alignment and reproducible verification.

```mermaid
flowchart LR
 PC[Program counter] --> IMEM[Instruction memory]
 IMEM --> DEC[Decoder and immediates]
 DEC --> REG[32 x 32 register file]
 REG --> ALU[ALU and branch comparison]
 ALU --> DMEM[Data memory interface]
 ALU --> WB[Writeback mux]
 DMEM --> WB
 WB --> REG
 ALU --> PC
 DEC --> TRAP[Halt and trap indicator]
```

## Implemented instruction families
- LUI, AUIPC, JAL and JALR
- BEQ, BNE, BLT, BGE, BLTU, BGEU
- LB, LH, LW, LBU, LHU; SB, SH, SW
- ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI
- ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND
- FENCE as a no-op under the documented ordered-memory model; ECALL/EBREAK halt with a cause

Memory interface uses separate instruction and data ports with combinational read and byte-enable writes at the rising clock edge. 32-bit word addresses are aligned, little-endian byte lanes. No wait states or backpressure are supported. Misaligned data accesses and control transfers trap. The core halts on illegal instructions; it does not implement privileged trap entry, CSR, interrupts, MMU or extensions.

## Reproduce
Install Python 3, Icarus Verilog and Yosys. Run:
```sh
make sim
make synth
```
The standard-library Python generator produces a test program and independent signatures; the testbench checks signature stores and expected terminal trap codes. CI also uploads the generated memory images and actual VCD. See [verification plan](docs/VERIFICATION.md) and [interview guide](docs/INTERVIEW.md).

## Verified results
[CI passed](https://github.com/hrushikeshgalagali/riscv-rv32i-core/actions/runs/51910235227): 222 signature comparisons, six separate trap programs, generic Yosys synthesis (7,832 cells, zero structural problems). [Executed logs summary](docs/RESULTS.md). Generated programs and VCD are downloadable as the CI artifact.

Specification reference: [RISC-V RV32I base integer instruction set v2.1](https://docs.riscv.org/reference/isa/v20240411/unpriv/rv32.html). No formal compliance, timing closure, hardware execution, CPU benchmark or full architectural test-suite result is claimed.

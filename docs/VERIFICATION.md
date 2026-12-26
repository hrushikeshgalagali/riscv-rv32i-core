# Verification plan
| Feature | Test |
|---|---|
| x0 constant, ALU and signed/unsigned comparisons | Independent expected signature words |
| Immediate sign extension and shifting | Directed operations incl. negative immediates |
| Loads and stores | Byte/half/word loads, sign/zero extension, byte-lane masking |
| All six branch conditions | Taken and not-taken directed programs |
| PC-relative and indirect jumps | JAL/JALR link values and skipped instruction check |
| Invalid/misaligned instructions | Separate trap programs |
| Random ALU | 180 seeded random register operations with a Python integer oracle |
| Synthesis | Generic Yosys and structural check |

Generator uses the public RV32I field layout to encode instructions directly; no assembler dependencies. The signature port is in the testbench only, not part of the processor architecture. Current testing is not exhaustive or an official RISC-V architectural compliance suite. Test results will be recorded from CI; no pre-claimed pass.

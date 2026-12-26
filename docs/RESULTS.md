# Executed results

26 December 2026: [GitHub Actions run](https://github.com/hrushikeshgalagali/riscv-rv32i-core/actions/runs/51910235227), source commit `f937e0d493562426b6fa5b5465b3f91897cbf2ac`.

```
RV32I PASS build/main.hex signatures=222 trap=3 cycles=1203
RV32I PASS build/illegal.hex signatures=0 trap=2 cycles=1
RV32I PASS build/mul.hex signatures=0 trap=2 cycles=1
RV32I PASS build/load_unaligned.hex signatures=0 trap=4 cycles=1
RV32I PASS build/store_unaligned.hex signatures=0 trap=6 cycles=1
RV32I PASS build/jal_unaligned.hex signatures=0 trap=0 cycles=1
RV32I PASS build/ecall.hex signatures=0 trap=11 cycles=1
```

Main test: 222 expected signatures, including 180 randomized ALU operations. Six additional independent trap programs all passed. Yosys generic synthesis: 7,832 cells, zero structural problems. CI uploaded generated hex images and actual VCD (artifact ID 17897521888). Initial run failed at a sized literal ternary lexer ambiguity; corrected source passed. These tests do not prove complete RV32I compliance, full coverage, timing closure or physical hardware execution.

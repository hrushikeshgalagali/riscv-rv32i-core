# Interview guide

1. **Why single-cycle?** One architectural step per cycle makes datapath and control visible. It requires combinational memory and has a long critical path; a pipeline or multicycle state machine improves timing flexibility.
2. **What is sign extension?** Replicate an immediate's sign bit to form a signed 32-bit operand before arithmetic.
3. **How does x0 remain zero?** Reads return zero and writes are ignored.
4. **JAL vs JALR?** JAL uses PC-relative immediate; JALR adds an immediate to a register and clears bit zero. Both write the next sequential PC into the destination.
5. **What do byte enables do?** A store activates only the matching lane(s); loads choose the requested byte/halfword and extend as required.
6. **Why independent signatures?** Test the architectural output against a separate Python reference, rather than simply inspecting waves.
7. **What is missing for a practical SoC?** Bus handshakes, exceptions, privileged state, interrupts, debug and timing/area work.

Exercises: add a memory-stall handshake, backwards-loop test, independently assembled C program, reference-model differential test at every retired instruction, then compare synthesis before/after a pipeline.

.PHONY: gen sim synth
gen:
	python3 tools/gen_tests.py
sim: gen
	iverilog -g2012 -s tb_rv32i -o rv32i.out rtl/rv32i_core.sv tb/tb_rv32i.sv
	@set -e; while read name count cause words; do \
		timeout 60s vvp rv32i.out +program=build/$$name.hex +sig=build/$$name.sig +count=$$count +cause=$$cause +words=$$words; \
	done < build/cases.tsv
synth:
	yosys -Q -T -p 'read_verilog -sv rtl/rv32i_core.sv; hierarchy -check -top rv32i_core; synth -top rv32i_core; check -assert; stat'

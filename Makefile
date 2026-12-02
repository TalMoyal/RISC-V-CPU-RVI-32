# RV32I-subset CPU: single-cycle and 5-stage pipeline
#
#   make            run all tests (same as: make test)
#   make unit       unit tests of the building blocks
#   make cpu        single-cycle and pipeline integration tests
#   make compare    single-cycle vs pipeline on every program in programs/
#   make clean      remove simulation outputs
#
# A test fails if its output contains "FAILED" or "MISMATCH",
# or if it does not compile. "sorry: constant selects" lines from
# iverilog are known warnings and are hidden.

IVERILOG := iverilog -g2012
VVP      := vvp
BUILD    := build
RTL      := $(wildcard rtl/*.sv)
PROGRAMS := $(wildcard programs/*.hex)

UNIT_TB := alu_tb decoder_tb immediate_generator_tb register_file_tb \
           data_memory_tb instruction_memory_tb program_counter_tb datapath_tb

CPU_TB  := cpu_tb cpu_beq_tb \
           cpu_pipelined_tb cpu_pipelined_hazard_tb \
           cpu_pipelined_load_use_tb cpu_pipelined_load_store_tb \
           cpu_pipelined_load_use_rd_tb \
           cpu_pipelined_beq_tb cpu_pipelined_beq_not_taken_tb

.PHONY: test unit cpu compare clean

test:
	@rm -f $(BUILD)/failures
	@$(MAKE) --no-print-directory unit cpu compare KEEP=1
	@echo "========================================"
	@if [ -s $(BUILD)/failures ]; then \
		echo "FAILED tests:"; cat $(BUILD)/failures; exit 1; \
	else \
		echo "ALL TESTS PASSED"; \
	fi

unit cpu:
	@mkdir -p $(BUILD)
	@[ -n "$(KEEP)" ] || rm -f $(BUILD)/failures
	@for t in $(if $(filter unit,$@),$(UNIT_TB),$(CPU_TB)); do \
		rm -f $(BUILD)/$$t.out; \
		$(IVERILOG) -o $(BUILD)/$$t.out $(RTL) tb/$$t.sv 2>&1 | grep -v sorry || true; \
		if [ ! -f $(BUILD)/$$t.out ]; then \
			echo "[COMPILE ERROR] $$t"; echo "$$t (compile)" >> $(BUILD)/failures; continue; \
		fi; \
		out=$$($(VVP) $(BUILD)/$$t.out 2>&1); \
		pass=$$(echo "$$out" | grep -c "PASSED"); \
		fail=$$(echo "$$out" | grep -c "FAILED"); \
		if [ $$fail -eq 0 ]; then \
			echo "[PASS] $$t ($$pass checks)"; \
		else \
			echo "[FAIL] $$t"; echo "$$out" | grep "FAILED"; echo "$$t" >> $(BUILD)/failures; \
		fi; \
	done

compare:
	@mkdir -p $(BUILD)
	@[ -n "$(KEEP)" ] || rm -f $(BUILD)/failures
	@rm -f $(BUILD)/cpu_compare_tb.out
	@$(IVERILOG) -o $(BUILD)/cpu_compare_tb.out $(RTL) tb/cpu_compare_tb.sv 2>&1 | grep -v sorry || true
	@for p in $(PROGRAMS); do \
		out=$$($(VVP) $(BUILD)/cpu_compare_tb.out +prog=$$p 2>&1); \
		if echo "$$out" | grep -q "MISMATCH"; then \
			echo "[FAIL] compare $$p"; echo "$$out" | grep "MISMATCH"; echo "compare $$p" >> $(BUILD)/failures; \
		else \
			echo "[PASS] compare $$p"; \
		fi; \
	done

clean:
	rm -rf $(BUILD) *.vcd *.out

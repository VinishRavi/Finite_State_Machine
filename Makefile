IVERILOG ?= iverilog
VVP ?= vvp
VERILATOR ?= verilator
GTKWAVE ?= gtkwave
BUILD_DIR ?= build

.PHONY: all sim lint wave clean

all: sim

sim: $(BUILD_DIR)/moore_test $(BUILD_DIR)/mealy_test
	$(VVP) $(BUILD_DIR)/moore_test
	$(VVP) $(BUILD_DIR)/mealy_test

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(BUILD_DIR)/moore_test: src/fsm_seq_detector.v sim/tb_fsm_seq_detector.v | $(BUILD_DIR)
	$(IVERILOG) -g2005 -o $@ $^

$(BUILD_DIR)/mealy_test: src/fsm_seq_detector_mealy.v sim/tb_fsm_seq_detector_mealy.v | $(BUILD_DIR)
	$(IVERILOG) -g2005 -o $@ $^

lint:
	$(VERILATOR) --lint-only -Wall src/fsm_seq_detector.v
	$(VERILATOR) --lint-only -Wall src/fsm_seq_detector_mealy.v

wave: sim
	$(GTKWAVE) docs/fsm_seq_detector.vcd

clean:
	rm -rf $(BUILD_DIR)






# RISC-V CPU Makefile
# Supports simulation and FPGA synthesis

# Configuration
CPU_FREQ = 50000000  # 50MHz
SIM_TIME = 1000000   # Simulation time limit

# Directories
SRC_DIR = src
SIM_DIR = sim
FPGA_DIR = fpga
TEST_DIR = testcase
BUILD_DIR = testspace

# Tools
IVERILOG = iverilog
VVP = vvp
GTKWAVE = gtkwave
YOSYS = yosys
NEXTPNR = nextpnr-ice40
ICEPACK = icepack

# Source files
RTL_FILES = $(SRC_DIR)/cpu.v $(SRC_DIR)/common/ram.v $(SRC_DIR)/common/uart.v
SIM_FILES = $(SIM_DIR)/tb_cpu.v $(RTL_FILES)

# Default target
all: sim

# Simulation
sim: $(BUILD_DIR)/sim.out

$(BUILD_DIR)/sim.out: $(SIM_FILES)
	@mkdir -p $(BUILD_DIR)
	$(IVERILOG) -o $@ $^

run-sim: $(BUILD_DIR)/sim.out
	@cd $(BUILD_DIR) && $(VVP) sim.out

wave: $(BUILD_DIR)/sim.out
	@cd $(BUILD_DIR) && $(VVP) sim.out +vcd
	@if [ -f $(BUILD_DIR)/cpu.vcd ]; then $(GTKWAVE) $(BUILD_DIR)/cpu.vcd &; fi

# FPGA synthesis (for IceStick)
fpga: $(BUILD_DIR)/cpu.bin

$(BUILD_DIR)/cpu.json: $(RTL_FILES)
	@mkdir -p $(BUILD_DIR)
	$(YOSYS) -p "synth_ice40 -json $@" $^

$(BUILD_DIR)/cpu.asc: $(BUILD_DIR)/cpu.json
	$(NEXTPNR) --ice40 hx1k --package tq144 --pcf $(FPGA_DIR)/ice40.pcf --json $< --asc $@

$(BUILD_DIR)/cpu.bin: $(BUILD_DIR)/cpu.asc
	$(ICEPACK) $< $@

# Test cases
test: test-sim

test-sim:
	@echo "Running simulation tests..."
	@for test in $(TEST_DIR)/sim/*.bin; do \
		if [ -f "$$test" ]; then \
			echo "Testing $$test"; \
			cp "$$test" $(BUILD_DIR)/test.bin; \
			$(MAKE) run-sim SIM_TIME=$(SIM_TIME) || exit 1; \
		fi; \
	done

test-fpga:
	@echo "Running FPGA tests..."
	@for test in $(TEST_DIR)/fpga/*.bin; do \
		if [ -f "$$test" ]; then \
			echo "Testing $$test on FPGA"; \
			cp "$$test" $(BUILD_DIR)/test.bin; \
			$(MAKE) fpga || exit 1; \
		fi; \
	done

# Build test programs
build-tests:
	@echo "Building test programs..."
	@cd $(TEST_DIR) && $(MAKE) all

# Clean
clean:
	rm -rf $(BUILD_DIR)/*

# Help
help:
	@echo "Available targets:"
	@echo "  all        - Build simulation (default)"
	@echo "  sim        - Build simulation binary"
	@echo "  run-sim    - Run simulation"
	@echo "  wave       - Run simulation and open waveform viewer"
	@echo "  fpga       - Build FPGA bitstream"
	@echo "  test       - Run all tests"
	@echo "  test-sim   - Run simulation tests"
	@echo "  test-fpga  - Run FPGA tests"
	@echo "  build-tests - Build test programs"
	@echo "  clean      - Clean build directory"
	@echo "  help       - Show this help"

.PHONY: all sim run-sim wave fpga test test-sim test-fpga build-tests clean help




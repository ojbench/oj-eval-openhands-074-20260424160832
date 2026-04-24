





# Makefile for building test programs

# Tools
RISCV_GCC = riscv64-unknown-elf-gcc
RISCV_OBJCOPY = riscv64-unknown-elf-objcopy
RISCV_OBJDUMP = riscv64-unknown-elf-objdump

# Flags
CFLAGS = -march=rv32ic -mabi=ilp32 -nostdlib -fno-builtin -O0
LDFLAGS = -T linker.ld

# Directories
SIM_DIR = sim
FPGA_DIR = fpga
BUILD_DIR = ../../testspace

# Test programs
SIM_TESTS = $(SIM_DIR)/simple_test.S
FPGA_TESTS = $(FPGA_DIR)/*.S

# Default target
all: sim-tests

# Simulation tests
sim-tests: $(patsubst $(SIM_DIR)/%.S,$(BUILD_DIR)/%.bin,$(SIM_TESTS))

$(BUILD_DIR)/%.bin: $(SIM_DIR)/%.S
	@mkdir -p $(BUILD_DIR)
	$(RISCV_GCC) $(CFLAGS) -c $< -o $(BUILD_DIR)/$*.o
	$(RISCV_GCC) $(CFLAGS) $(LDFLAGS) $(BUILD_DIR)/$*.o -o $(BUILD_DIR)/$*.elf
	$(RISCV_OBJCOPY) -O binary $(BUILD_DIR)/$*.elf $@
	$(RISCV_OBJDUMP) -d $(BUILD_DIR)/$*.elf > $(BUILD_DIR)/$*.dump

# FPGA tests
fpga-tests: $(patsubst $(FPGA_DIR)/%.S,$(BUILD_DIR)/%.bin,$(FPGA_TESTS))

$(BUILD_DIR)/%.bin: $(FPGA_DIR)/%.S
	@mkdir -p $(BUILD_DIR)
	$(RISCV_GCC) $(CFLAGS) -c $< -o $(BUILD_DIR)/$*.o
	$(RISCV_GCC) $(CFLAGS) $(LDFLAGS) $(BUILD_DIR)/$*.o -o $(BUILD_DIR)/$*.elf
	$(RISCV_OBJCOPY) -O binary $(BUILD_DIR)/$*.elf $@
	$(RISCV_OBJDUMP) -d $(BUILD_DIR)/$*.elf > $(BUILD_DIR)/$*.dump

# Linker script
linker.ld:
	@echo "OUTPUT_ARCH(riscv)" > linker.ld
	@echo "ENTRY(_start)" >> linker.ld
	@echo "MEMORY {" >> linker.ld
	@echo "  ram (rwx) : ORIGIN = 0x00000000, LENGTH = 128K" >> linker.ld
	@echo "}" >> linker.ld
	@echo "SECTIONS {" >> linker.ld
	@echo "  .text : { *(.text) } > ram" >> linker.ld
	@echo "  .data : { *(.data) } > ram" >> linker.ld
	@echo "  .bss : { *(.bss) } > ram" >> linker.ld
	@echo "}" >> linker.ld

# Clean
clean:
	rm -rf $(BUILD_DIR)/*.o $(BUILD_DIR)/*.elf $(BUILD_DIR)/*.bin $(BUILD_DIR)/*.dump linker.ld

# Help
help:
	@echo "Available targets:"
	@echo "  all        - Build simulation tests (default)"
	@echo "  sim-tests  - Build simulation test programs"
	@echo "  fpga-tests - Build FPGA test programs"
	@echo "  clean      - Clean build files"
	@echo "  help       - Show this help"

.PHONY: all sim-tests fpga-tests clean help





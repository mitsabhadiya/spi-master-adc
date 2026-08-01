# SPI Master Controller + ADC Interface — VHDL

SPI master controller designed from the protocol datasheet, integrated with a 10-bit ADC to build a complete data acquisition pipeline on Artix-7.

This started as a coursework exercise but I ended up going a lot further than the brief asked for — added a configurable clock divider, proper CS management and an output FIFO buffer so the downstream logic doesn't have to keep up with the ADC sample rate directly.

---

## Features

- SPI Mode 0 (CPOL=0, CPHA=0)
- Configurable clock divider — SCLK = FPGA_CLK / (2 * DIVIDER)
- 8 and 16-bit transfer support via generic
- Active-low chip select with configurable idle gap between transfers
- MISO sampled on rising edge, MOSI updated on falling edge
- 10-bit ADC result extracted from 16-bit SPI frame
- Output FIFO (16 x 10-bit) to buffer ADC results

---

## Files

```
spi-master-adc/
├── src/
│   ├── spi_master.vhd          # SPI master FSM
│   ├── adc_interface.vhd       # ADC frame decode and result extraction
│   ├── output_fifo.vhd         # 16-deep output buffer
│   └── top.vhd                 # Top-level wiring
├── tb/
│   ├── tb_spi_master.vhd       # SPI master unit testbench
│   └── tb_top.vhd              # System-level testbench with ADC model
├── constraints/
│   └── artix7.xdc
└── README.md
```

---

## How it works

The SPI master is a 4-state FSM: IDLE, TRANSFER, CS_HIGH, DONE.

In TRANSFER it clocks out MOSI while capturing MISO on each rising edge of SCLK. After 16 bits the CS goes high (CS_HIGH state holds it for a configurable number of clock cycles), then it returns to IDLE and asserts DONE for one cycle to signal valid data.

The ADC interface strips the leading null bit and trailing zero from the 16-bit frame to extract bits [13:4] (the 10-bit result) from a typical successive-approximation ADC.

---

## Testbench

The system testbench includes a behavioural ADC model that responds to SPI frames with incrementing values so you can verify the pipeline end-to-end without needing real hardware initially.

Run in ModelSim:
```bash
vcom src/spi_master.vhd src/adc_interface.vhd src/output_fifo.vhd src/top.vhd
vcom tb/tb_top.vhd
vsim tb_top
```

Self-checking — the testbench asserts on any unexpected output.

---

## Timing issues I hit

The self-checking testbench caught a timing fault where MOSI was updating on the wrong clock edge — I had the MISO sample and MOSI update both driven by the same edge, which would violate setup time on a real device. Caught it in sim before going anywhere near hardware.

Second issue was CS going low too early on the first transfer after power-on. Fixed by initialising the FSM state properly in the reset condition.

---

## Hardware verified

Deployed on Nexys A7. Measured SCLK, MOSI, MISO and CS on oscilloscope and confirmed timing against the ADC datasheet. ADC results captured match expected values.

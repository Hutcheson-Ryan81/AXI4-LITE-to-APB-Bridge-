# AXI4-Lite to APB Bridge

Technical report

## 1. How the bridge handles a request

I built a 32-bit bridge so an AXI4-Lite controller could read from and write to an APB peripheral. The bridge acts as the AXI slave and the APB master. I kept the state machine simple by handling one request at a time.

On AXI4-Lite, the write address (AW) and data (W) can arrive on different clocks. I saved each one separately so either could arrive first. As soon as either part of a write is pending or valid, the bridge holds off new reads until the write finishes.

| State | What the bridge does |
| --- | --- |
| IDLE_S | Accepts a read or collects the two parts of a write. |
| SETUP_S | Raises PSEL and holds PENABLE low for one cycle. |
| ACCESS_S | Raises PENABLE and holds the transfer steady until PREADY goes high. |
| RESP_S | Keeps the AXI response valid until the requester accepts it. |

Each bit of PSTRB selects one byte to write. For reads, I set all four bits to zero. If the peripheral reports an error through PSLVERR, the bridge sends SLVERR back to the AXI controller.

## 2. How I tested the bridge

I used a 32-word memory as the APB peripheral in my SystemVerilog testbench. Each word holds four bytes, so the last valid word starts at 0x7C. I checked that a read at 0x7C worked and that a read at 0x80 returned an error. I ran the tests in EDA Playground using Synopsys VCS.

In Test 2, I sent the address three clocks before the data and wrote 0x12345678 to 0x08. In Test 10, I tried writing 0xFFFF0000 to the same address with all four byte strobes off. I read back 0x12345678, just as I expected.

I also held the bridge in ACCESS_S for four wait cycles and checked that the address, data and control signals stayed the same. Other tests covered partial writes, delayed AXI responses, simultaneous requests and a reset during a transfer.

The SystemVerilog bridge passed all 17 test groups, including 40 randomized transactions checked against a second copy of the memory. My Verilog-2005 version passed an earlier set of 12 groups. I have not formally checked that the two versions behave identically.

## 3. Synthesis and lint

I grouped the APB signals in a SystemVerilog interface for simulation. For synthesis, I used individual ports in Verilog-2005 and left out the test memory.

I ran Yosys with synth -noabc. It reported 198 generic cells, including 108 flip-flops, and its structural check found no problems. I suppressed a Verilator warning about the filename differing from the module name. The lint run reported no other design warnings.

## 4. FPGA timing analysis

I used Quartus Prime Lite 25.1 and targeted the Cyclone IV E EP4CE115F29C7. The bridge used 65 logic elements, 112 registers and 253 of the 529 I/O pins. Quartus counts resources on the FPGA, so I kept those numbers separate from the Yosys cell count.

| Measurement | Final Quartus result |
| --- | --- |
| Clock period | 10 ns (100 MHz) |
| Restricted Fmax at the slow 85°C corner | 101.52 MHz |
| Worst setup slack at the slow 85°C corner | +0.150 ns |
| Worst hold slack at the slow 85°C corner | +0.402 ns |
| Worst hold slack at the fast 0°C corner | +0.181 ns |
| Unconstrained paths in the final summary | 0 |

When I first set the clock to 100 MHz, Quartus reported 188.22 MHz and 128 logic elements. That looked like plenty of room until I checked the list of unconstrained paths. I had left out timing requirements for many of the inputs and outputs.

I added example I/O delays of 0 ns minimum and 2 ns maximum, included clock uncertainty and marked the asynchronous reset as a false path. The final run covered those I/O paths and left just 0.150 ns of setup slack. I used this run to judge whether I met 100 MHz.

I rebuilt the Quartus project and constraints from my notes. The screenshots show the original runs. I have not measured the delays on a board or tested the bridge on a physical FPGA.

## Tools and assistance

I ran the simulations, synthesis and timing analysis. I used AI for code examples, debugging, testbench cleanup and help writing and formatting this report.

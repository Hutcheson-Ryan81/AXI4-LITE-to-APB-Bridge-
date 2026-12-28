# AXI4-Lite to APB Bridge

Technical report

## 1. How the bridge handles a request

I designed a 32-bit AXI4-Lite slave that acts as an APB master on the peripheral side. I limited the bridge to one transaction at a time so I could follow each request from the initial handshake through the response.

AXI4-Lite uses separate channels for the write address (AW) and write data (W). If the address arrives first, the bridge saves it until it receives the data. It also handles the reverse order. When a complete write and a read compete for the bus, the bridge gives the write priority.

| State | What the bridge does |
| --- | --- |
| IDLE_S | Accepts a read or collects the two parts of a write. |
| SETUP_S | Raises PSEL and holds PENABLE low for one cycle. |
| ACCESS_S | Raises PENABLE and holds the transfer steady until PREADY goes high. |
| RESP_S | Keeps the AXI response valid until the requester accepts it. |

I used PSTRB to select which bytes to write and drove it low during reads. If the peripheral raises PSLVERR, the bridge returns an error through the AXI response channel.

## 2. Functional verification

I wrote a SystemVerilog testbench and ran it in EDA Playground using Synopsys VCS. I modeled the APB peripheral as 32 words of 32 bits each. I could vary the number of wait cycles, write individual bytes and check how the bridge handled invalid addresses. I left the memory model out of the synthesis project.

For example, in Test 2, I sent the address three cycles before the data and wrote 0x12345678 to address 0x08. In Test 10, I tried to overwrite that word with 0xFFFFFFFF while all four byte strobes were low. Reading back 0x12345678 confirmed that the peripheral had left the original word intact.

I also checked partial writes, delayed responses, simultaneous requests, consecutive transfers, long APB waits and resets during a transfer. All 17 test groups passed, including 40 repeatable randomized transactions that I checked against a reference memory.

The 17-group result applies to the interface-based SystemVerilog bridge. The flattened Verilog-2005 version passed an earlier 12-group suite. I have not run a formal equivalence check or a full protocol proof.

## 3. Synthesis and lint

I used a SystemVerilog interface to group the APB signals during simulation. For synthesis, I brought those signals out as individual ports in Verilog-2005 so I could use the bridge with my local tools.

I ran Yosys with synth -noabc. It reported 198 generic cells, including 108 flip-flops, and its structural check found no problems. I suppressed a Verilator warning about the filename differing from the module name. The lint run reported no other design warnings.

## 4. FPGA timing analysis

I targeted the Cyclone IV E EP4CE115F29C7 in Quartus Prime Lite 25.1. Quartus mapped the design to 65 logic elements, 112 registers and 253 of the 529 available I/O pins. The logic element count reflects how Quartus fit the design to this device, so I kept it separate from the generic Yosys cell count.

| Measurement | Final Quartus result |
| --- | --- |
| Clock period | 10 ns (100 MHz) |
| Restricted Fmax at the slow 85°C corner | 101.52 MHz |
| Worst setup slack at the slow 85°C corner | +0.150 ns |
| Worst hold slack at the slow 85°C corner | +0.402 ns |
| Worst hold slack at the fast 0°C corner | +0.181 ns |
| Unconstrained paths in the final summary | 0 |

My early clock-only run used 128 logic elements and reported 188.22 MHz. Many external paths were still unconstrained. In an earlier timing report, I also traced a path from the idle state to s_axi_arready. That helped me understand how the state machine affected the ready signal, although the final fit could have a different critical path.

For the final analysis, I assumed external delays of 0 ns minimum and 2 ns maximum, included derived clock uncertainty and excluded the asynchronous reset with a false path. The bridge met my target by 0.150 ns on setup. Since I changed the constraints between runs, the difference in Fmax alone tells me very little about changes to the RTL.

I reconstructed the Quartus project and constraints from my notes. The screenshots show the original results. I have not measured board delays or tested the design on a physical FPGA.

## Technology and AI use

I worked on the bridge and testbench and ran the VCS, Yosys, Verilator and Quartus checks myself. I used AI for code examples, debugging suggestions and help writing and formatting the reports. I reviewed the code and checked the results against my own tool runs.

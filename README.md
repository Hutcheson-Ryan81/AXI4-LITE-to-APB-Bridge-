# AXI4-Lite to APB Bridge

I built this project to get more experience with RTL, bus protocols, and FPGA synthesis. The design is a 32-bit AXI4-Lite slave to APB master bridge. It accepts AXI read or write requests and handles the APB transaction on the peripheral side.

I started with an interface-based SystemVerilog design and a simulated APB memory peripheral, then made a flattened Verilog-2005 version for Yosys and Quartus. The idea was to work through more than simulation and see how control logic, handshakes, and timing constraints affect an FPGA implementation.

## Design and verification

The bridge uses a four-state FSM: `IDLE_S`, `SETUP_S`, `ACCESS_S`, and `RESP_S`. The write-address and write-data channels have separate buffers because AXI does not require them to arrive in the same cycle. The APB side holds its transfer signals while waiting for `PREADY`, and the AXI side holds responses until they are accepted.

I tested the interface-based version in EDA Playground using Synopsys VCS and a simulated 32-word APB peripheral. The final testbench has 17 test groups, including 40 deterministic randomized transactions. I ran the expanded suite and observed it pass. It checks different AW/W arrival orders, partial writes, response backpressure, invalid addresses, reset during transfers, simultaneous requests, and long wait states.

The flattened synthesis version was also tested using an earlier 12-group suite. The uploaded files do **not** include a full 17-group VCS transcript for that exact flattened version, so I am not claiming formal equivalence or exhaustive protocol coverage.

## Synthesis and FPGA results

The flattened bridge was checked with Yosys and Verilator and compiled in Quartus Prime Lite for a Cyclone IV E EP4CE115F29C7. These are tool results, not measurements from a physical FPGA board.

| Measurement | Result |
|---|---:|
| Yosys generic cells (no ABC mapping) | 198 |
| Yosys flip-flops | 108 |
| Quartus logic elements | 65 |
| Quartus registers | 112 |
| Device I/O pins used | 253 / 529 |
| Clock target | 100 MHz |
| Restricted Fmax, slow 85°C | 101.52 MHz |
| Worst setup slack, slow 85°C | +0.150 ns |
| Worst hold slack, slow 85°C | +0.402 ns |
| Worst hold slack, fast 0°C | +0.181 ns |

For timing, I used a 10 ns clock along with example 2 ns maximum I/O delays, 0 ns minimum delays, and derived clock uncertainty. The asynchronous reset input was excluded from this analysis. The final timing report showed that the design met the 100 MHz requirement, but with only 0.150 ns of setup margin.

The first clock-only compilation gave a higher Fmax, but many I/O paths were unconstrained. Those early and final results are not a controlled comparison of RTL optimizations; the timing assumptions were different. I kept the early screenshots to show why the constraints mattered.

## Problems I worked through

Most of the debugging came from handshake and scheduling details. I had to account for AXI write address and data arriving independently, keep the APB access stable during `PREADY` waits, and avoid responding before a transfer was complete. I also corrected APB `PSTRB` behavior during reads.

Another important step was making a synthesis-friendly version of the design. Yosys could work with flattened APB signals more easily than with the SystemVerilog interface, so I separated the original simulation version from the Verilog-2005 synthesis version. In Quartus, adding proper I/O timing constraints turned out to be as important as the RTL itself. The constrained design was much closer to the 100 MHz target than the clock-only run suggested.

The complete [technical report](1.Documentation/Technical_Report.md) and [project overview](1.Documentation/Project_Overview_and_Reflection.md) explain the design and my main takeaways.

## Files

The repository is organized in reading order:

- [1.Documentation](1.Documentation/) — project overview, report, test instructions, and engineering notes.
- [2.RTL_Designs_and_FPGA_Projects](2.RTL_Designs_and_FPGA_Projects/) — original SystemVerilog bridge and flattened Verilog-2005 synthesis project.
- [3.EDA_Simulation_and_Synthesis_Evidence](3.EDA_Simulation_and_Synthesis_Evidence/) — original Yosys log and verification details.
- [4.FPGA_Timing_Results](4.FPGA_Timing_Results/) — Quartus screenshots, measured report values, and example timing assumptions.

The source and timing-constraint files can be found in the second folder. The [final Quartus summary](4.FPGA_Timing_Results/Quartus_Screenshots/Final_Quartus_Flow_Summary.png) and [final setup result](4.FPGA_Timing_Results/Quartus_Screenshots/Final_Setup_Slack_Positive_0p150ns.png) are also included.

## Outcome

The bridge passed the reported simulation suites and the flattened implementation met the 100 MHz target under the example Quartus timing constraints. The most useful lesson for me was that a working RTL simulation does not automatically tell you whether the design is ready for implementation; synthesis, actual constraints, and critical-path analysis matter too.

## Technology and AI use

I worked through the RTL and personally ran and checked the reported VCS simulations, Yosys synthesis, Verilator lint, Quartus compilation, and timing reports. AI assisted with some code examples, debugging suggestions, and preparing the documentation. I reviewed the results and performed the reported tool runs myself.

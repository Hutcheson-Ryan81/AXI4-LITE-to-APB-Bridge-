# AXI4-Lite to APB Bridge

I built a 32-bit bridge that buffers AXI write addresses and data independently, holds APB transfers steady during wait states, and keeps AXI responses valid until accepted.

[Technical report (PDF)](1.Docs/Technical_Report.pdf) · [Project reflection (PDF)](1.Docs/Project_Overview_and_Reflection.pdf) · [Reproduce the checks](1.Docs/REPRODUCING_RESULTS.md) · [Results and screenshots](4.Results/README.md)

## Two implementations

| Purpose | Source | Reported results |
| --- | --- | --- |
| Functional simulation | [SystemVerilog bridge](2.Simulation/design.sv) · [Testbench](2.Simulation/testbench.sv) | All 17 VCS test groups passed, including 40 randomized transactions. |
| FPGA synthesis | [Flattened Verilog-2005 bridge](3.Synthesis/axi_to_apb_bridge_verilog2005.v) · [Yosys log](4.Results/yosys_original_console_log.txt) | Quartus used [65 logic elements](4.Results/Quartus/Final_Quartus_Flow_Summary.png) and met 100 MHz with [+0.150 ns setup slack](4.Results/Quartus/Final_Setup_Slack_Positive_0p150ns.png). |

The interface-based testbench exercises independent channel arrivals, byte writes, stalls, reset and error handling. I flattened the APB signals for synthesis. The flattened version passed an earlier 12-group suite. Formal equivalence and physical board testing remain unverified.

The original timing screenshots use example I/O constraints. The included Quartus project and constraints were reconstructed from my notes.

## Technology and AI use

I worked on the RTL and personally ran and checked the reported VCS simulations, Yosys synthesis, Verilator lint, Quartus compilation, and timing reports. AI assisted with some code examples and ideas, debugging suggestions, and preparing the documentation. I reviewed the results and performed the reported tool runs myself.

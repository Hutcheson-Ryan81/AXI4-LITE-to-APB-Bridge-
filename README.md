# AXI4-Lite to APB Bridge

I built this 32-bit bridge to learn how two buses with different timing requirements work together. A write can arrive in pieces on AXI4-Lite, but the APB peripheral needs the address and data together. I used separate buffers so the bridge can accept either one first.

[Technical report (PDF)](1.Docs/Technical_Report.pdf) · [Project reflection (PDF)](1.Docs/Project_Overview_and_Reflection.pdf) · [Reproduce the checks](1.Docs/REPRODUCING_RESULTS.md) · [Results and screenshots](4.Results/README.md)

## Two implementations

| Purpose | Source | Reported results |
| --- | --- | --- |
| Functional simulation | [SystemVerilog bridge](2.Simulation/design.sv) · [Testbench](2.Simulation/testbench.sv) | All 17 VCS test groups passed, including 40 randomized transactions. |
| FPGA synthesis | [Flattened Verilog-2005 bridge](3.Synthesis/axi_to_apb_bridge_verilog2005.v) · [Yosys log](4.Results/yosys_original_console_log.txt) | Quartus used [65 logic elements](4.Results/Quartus/Final_Quartus_Flow_Summary.png) and met 100 MHz with [+0.150 ns setup slack](4.Results/Quartus/Final_Setup_Slack_Positive_0p150ns.png). |

I tested what happened when the address and data arrived three cycles apart, when the peripheral kept the bridge waiting and when the requester delayed accepting a response. I also ran an earlier 12-group suite on the flattened version. I haven't formally checked equivalence or tested either version on a board.

I reconstructed the Quartus project from my notes. The screenshots show my original runs with example I/O delays.

## Technology and AI use

I worked on the bridge and testbench and ran the VCS, Yosys, Verilator and Quartus checks myself. I used AI for code examples, debugging suggestions and help writing and formatting the reports. I reviewed the code and checked the results against my own tool runs.

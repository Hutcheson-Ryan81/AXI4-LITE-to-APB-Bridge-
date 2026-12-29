# AXI4-Lite to APB Bridge

I built this 32-bit bridge to learn how two buses with different timing requirements work together. A write can arrive in pieces on AXI4-Lite, but the APB peripheral needs the address and data together. I used separate buffers so the bridge can accept either one first.

[Technical report (PDF)](1.Docs/Technical_Report.pdf) · [Project reflection (PDF)](1.Docs/Project_Overview_and_Reflection.pdf) · [Reproduce the checks](1.Docs/REPRODUCING_RESULTS.md) · [Results and screenshots](4.Results/README.md)

## Two implementations

| Purpose | Source | Reported results |
| --- | --- | --- |
| Functional simulation | [SystemVerilog bridge](2.Simulation/design.sv) · [Testbench](2.Simulation/testbench.sv) | All 17 VCS test groups passed, including 40 randomized transactions. |
| FPGA synthesis | [Flattened Verilog-2005 bridge](3.Synthesis/axi_to_apb_bridge_verilog2005.v) · [Yosys log](4.Results/yosys_original_console_log.txt) | Quartus used [65 logic elements](4.Results/Quartus/Final_Quartus_Flow_Summary.png) and met 100 MHz with [+0.150 ns setup slack](4.Results/Quartus/Final_Setup_Slack_Positive_0p150ns.png). |

I sent the address and data three clocks apart in both orders. I also made the peripheral wait and checked that the bridge held the transfer steady. The Verilog-2005 version passed an earlier set of 12 test groups. I haven’t formally checked equivalence or tested the bridge on a board.

I reconstructed the Quartus project from my notes. The screenshots show my original runs with example I/O delays.

## Tools and assistance

I ran the VCS simulations, Yosys synthesis and Quartus timing analysis. I used AI for code examples, debugging, testbench cleanup and help writing and formatting the reports.

# AXI4-Lite to APB Bridge — Project Overview and Reflection

## Project idea

I wanted a digital-design project involving real bus protocols instead of just an isolated FSM. AXI4-Lite is used for memory-mapped communication, while APB is a simpler interface often used for peripherals. The goal was to bridge the two while respecting both sides' handshakes.

## What I built

I built a 32-bit AXI4-Lite slave to APB master bridge. The design handles one transaction at a time and uses four states to accept a request, start the APB setup, wait in the access phase, and return the AXI response. I buffered the AXI write-address and write-data channels independently because they can arrive on different cycles.

I used a simulated 32-word APB memory with byte strobes and configurable wait cycles. My expanded SystemVerilog testbench contained 17 groups and 40 deterministic randomized transactions; I ran the suite and observed it pass in Synopsys VCS on EDA Playground.

After that I made a flat-port Verilog-2005 version for synthesis, ran Yosys and Verilator, and compiled it for a Cyclone IV E FPGA with Quartus Prime Lite. An earlier TB with 12 tests passed for the simplified implementation. 

## Results

The final Quartus compilation reported 65 logic elements, 112 registers, an estimated restricted Fmax of 101.52 MHz, and +0.150 ns of worst setup slack against the 100 MHz clock target. Worst hold slack was +0.402 ns at the slow 85°C corner and +0.181 ns at the fast 0°C corner. 

## What I learned

The most important thing was separating functional verification from timing closure. At first, I was checking whether the bridge just completed transactions correctly. The synthesis work showed how AXI-ready logic turns into actual FPGA resources/gates, and the Quartus runs showed that the constraints used during timing analysis can change the result a lot.

The early clock-only run looked much faster because it left external paths unconstrained. With example I/O delays and clock uncertainty added, the final setup margin was much smaller. That taught me to pay attention to what a timing report actually shows rather than relying only on Fmax.

## Outcome

This project gave me experience with SystemVerilog interfaces, AXI/APB handshakes, testbenches, RTL synthesis, FPGA resource reports, and timing analysis. It has been simulated and analyzed in FPGA tools/softwares.

## Technology and AI use

I ran and checked the simulations, synthesis, linting, and Quartus timing analysis myself. AI helped with code examples, some debugging, and preparing the final write-up. I reviewed the code and the results reported here.

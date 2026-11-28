# AXI4-Lite to APB Bridge — Technical Report

## Goal and architecture

This personal RTL project implements a 32-bit AXI4-Lite slave that forwards read and write operations to an APB master interface. The bridge handles one AXI request at a time. It captures the write-address and write-data channels independently and sequences the transfer through `IDLE_S`, `SETUP_S`, `ACCESS_S`, and `RESP_S`.

During APB SETUP, `PSEL` is asserted while `PENABLE` stays low. In ACCESS, both are asserted until the peripheral raises `PREADY`. Once APB finishes, the bridge presents the corresponding AXI read or write response. The response remains valid until accepted. APB `PSLVERR` is forwarded through the AXI response code, and `PSTRB` carries the write strobes. The design drives `PSTRB` low during read operations.

AXI AW and W channels can arrive separately. Buffering them is important because it would be incorrect to assume they are valid together. When a write is ready and a read request appears at the same time, this design prioritizes the write. This is a limited-throughput, one-transaction-at-a-time bridge, not a design supporting multiple outstanding AXI transfers.

## Simulation

The simulation test setup includes an APB memory peripheral with 32 words of 32 bits, byte-lane writes, invalid-address errors, and configurable access wait states. It is a test component and was not included in the synthesized bridge.

The final interface-based SystemVerilog testbench has 17 test groups and 40 deterministic randomized operations. The reported VCS run passed all groups. It exercises independent AW/W timing, partial strobes, response backpressure, address errors, reset in flight, simultaneous read/write requests, APB stalls, and consecutive transfers.

The synthesizable Verilog-2005 bridge was also included in the EDA Playground workflow and passed an earlier 12-group suite. The repository does not contain a saved 17-group log for that exact flattened version, and the work was not formally verified.

## Generic synthesis and lint

Yosys generic synthesis (`synth -noabc`) completed with 198 generic cells and 108 flip-flops. Its structural check reported zero problems. Verilator lint ran without remaining reported design warnings after a filename-versus-module-name warning was suppressed. These generic counts are not FPGA logic-element counts.

## FPGA implementation and timing

Quartus Prime Lite 25.1 targeted the Cyclone IV E EP4CE115F29C7 (DE2-115 FPGA). The final fitted design reported 65 logic elements, 112 registers, and 253 of 529 device I/O pins.

| Result | Final Quartus report |
|---|---:|
| Clock constraint | 10.000 ns (100 MHz) |
| Restricted Fmax (slow 85°C) | 101.52 MHz |
| Worst setup slack (slow 85°C) | +0.150 ns |
| Worst hold slack (slow 85°C) | +0.402 ns |
| Worst hold slack (fast 0°C) | +0.181 ns |
| Unconstrained paths/ports (final summary) | 0 reported |

The final analysis assumed 2 ns maximum and 0 ns minimum delays for external inputs/outputs and included derived clock uncertainty. The asynchronous active-low reset was excluded using a false-path constraint. These are example constraints, not board-level timing measurements. The included `.sdc` was reconstructed from the original run notes and is explicitly identified as a reproduction template, not the original signed-off SDC.

An earlier clock-only compilation reported 128 logic elements and an Fmax of 188.22 MHz, but it left many I/O paths unconstrained. It would be misleading to call that an RTL improvement or compare the numbers without acknowledging the different timing assumptions.

An earlier interactive Timing Analyzer run identified a path from `current_state.IDLE_S` to `s_axi_arready`, suggesting AXI-ready control logic as a candidate timing bottleneck. Because this was not the final 65-LE fitted run, it should not be presented as the final critical path.

## Main engineering issues

First, AXI AW and W arrivals need separate buffering, otherwise the bridge can lose writes whose channels are separated in time. Second, APB access signals must remain stable while `PREADY` is low; accepting or responding early would break the handshake. Third, address errors, byte-write strobes, and AXI backpressure require verification beyond a basic read/write demonstration.

The other major challenge was getting results from FPGA tools. A SystemVerilog interface is convenient for testbenches, but the separate flattened Verilog-2005 module was more practical for the local synthesis flow. The Quartus timing work also made it clear that I/O constraints can matter just as much as the internal FSM logic.

## Outcome

The project produced a functioning simulated bridge and a synthesized FPGA-targeted implementation that met its specified 100 MHz timing requirement under the experimental constraints. Physical hardware testing and full formal protocol verification have not been performed.

## Technology and AI use

I worked on the RTL and TB and personally ran the reported simulations, Yosys, Verilator, and Quartus checks. AI assisted with some code examples, debugging guidance, and preparing this report. I reviewed the source and tool outputs before recording the results.

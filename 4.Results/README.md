# Bridge verification and timing

[Final metrics](final_metrics.csv) · [Yosys console log](yosys_original_console_log.txt) · [SystemVerilog testbench](../2.Simulation/testbench.sv)

The original SystemVerilog simulation passed 17 groups, including 40 randomized transactions. The flattened version passed an earlier 12-group suite. No formal equivalence check was performed.

## Timing constraints

| Metric | Early clock-only run | Final constrained run |
|---|---:|---:|
| Logic elements | 128 | 65 |
| Restricted Fmax | 188.22 MHz | 101.52 MHz |
| Clock period | 10 ns | 10 ns |
| I/O delays | Not fully constrained | Example 2 ns max / 0 ns min |
| Worst setup slack | Not comparable | +0.150 ns (slow 85°C) |

The final run also reported 112 registers, +0.402 ns worst hold slack (slow 85°C), and +0.181 ns worst hold slack (fast 0°C). The final unconstrained-path summary reported zero paths, with the asynchronous reset excluded from the analysis.

One earlier Timing Analyzer run showed a critical path from the FSM's `IDLE_S` state to `s_axi_arready`. That report is kept as evidence of a timing investigation but was not from the final fitted version.

The lesson from these measurements is that an Fmax figure means little without checking the timing constraints and which paths were analyzed. Both runs are useful for understanding the workflow, but they should not be compared as if they were the same implementation with only RTL changes.


## FPGA timing screenshots and results

These files are the original screenshots submitted during the project, not regenerated timing reports or physical FPGA measurements. The later reports reflect Quartus Prime Lite 25.1 for the Cyclone IV E EP4CE115F29C7.

| Evidence | Screenshot |
|---|---|
| Final resource utilization: 65 logic elements / 112 registers | [Quartus Flow Summary](Quartus/Final_Quartus_Flow_Summary.png) |
| Restricted Fmax: 101.52 MHz | [Final Fmax](Quartus/Final_Restricted_Fmax_101p52MHz.png) |
| Setup slack +0.150 ns at slow 85°C | [Final setup](Quartus/Final_Setup_Slack_Positive_0p150ns.png) |
| Hold slack +0.402 ns slow 85°C | [Final slow-corner hold](Quartus/Final_Hold_Slack_Slow_0p402ns.png) |
| Hold slack +0.181 ns fast 0°C | [Final fast-corner hold](Quartus/Final_Hold_Slack_Fast_0p181ns.png) |
| Unconstrained paths count in final summary | [Timing coverage](Quartus/Final_Unconstrained_Paths_Zero.png) |
| Earlier interactive critical path | [AXI ARREADY path](Quartus/Earlier_Interactive_Critical_Path_ARREADY.png) |
| Earlier clock-only baseline | [Flow](Quartus/Early_Clock_Only_Flow_Baseline.png) / [Fmax](Quartus/Early_Clock_Only_Fmax_Baseline.png) |

The original `.qsf` and final `.sdc` were not archived. An example reconstructed SDC and Quartus project scaffold are included under the synthesis bridge folder but are not the original settings files used to generate the reported numbers. The external timing assumptions are illustrative.

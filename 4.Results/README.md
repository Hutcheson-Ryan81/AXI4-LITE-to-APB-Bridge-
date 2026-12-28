# Bridge verification and timing

[Final metrics](final_metrics.csv) · [Yosys console log](yosys_original_console_log.txt) · [SystemVerilog testbench](../2.Simulation/testbench.sv)

I ran 17 test groups on the SystemVerilog bridge, including 40 randomized transactions. The Verilog-2005 version passed an earlier 12-group suite. I haven't formally checked equivalence.

## Timing constraints

| Metric | Early clock-only run | Final constrained run |
|---|---:|---:|
| Logic elements | 128 | 65 |
| Restricted Fmax | 188.22 MHz | 101.52 MHz |
| Clock period | 10 ns | 10 ns |
| I/O delays | Not fully constrained | Example 2 ns max / 0 ns min |
| Worst setup slack | Not comparable | +0.150 ns (slow 85°C) |

I first constrained only the clock. That left many I/O paths out of the analysis, so I added example input and output delays and derived clock uncertainty. I excluded the asynchronous reset. The two runs cover different paths, which is why I used the final run to judge whether the bridge met 100 MHz.

In an earlier fit I traced a delay from the idle state to `s_axi_arready`. I kept that screenshot below to show how I investigated the ready signal. The final fit used 65 logic elements and could have a different critical path.

## Quartus screenshots

I used Quartus Prime Lite 25.1 and the Cyclone IV E EP4CE115F29C7. These are the results from my original runs.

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

I reconstructed the [Quartus files](../3.Synthesis/quartus/) from my notes. I have not measured the I/O delays on a physical board.

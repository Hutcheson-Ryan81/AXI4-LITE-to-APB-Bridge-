# FPGA timing screenshots and results

These files are the original screenshots submitted during the project, not regenerated timing reports or physical FPGA measurements. The later reports reflect Quartus Prime Lite 25.1 for the Cyclone IV E EP4CE115F29C7.

| Evidence | Screenshot |
|---|---|
| Final resource utilization: 65 logic elements / 112 registers | [Quartus Flow Summary](Quartus_Screenshots/Final_Quartus_Flow_Summary.png) |
| Restricted Fmax: 101.52 MHz | [Final Fmax](Quartus_Screenshots/Final_Restricted_Fmax_101p52MHz.png) |
| Setup slack +0.150 ns at slow 85°C | [Final setup](Quartus_Screenshots/Final_Setup_Slack_Positive_0p150ns.png) |
| Hold slack +0.402 ns slow 85°C | [Final slow-corner hold](Quartus_Screenshots/Final_Hold_Slack_Slow_0p402ns.png) |
| Hold slack +0.181 ns fast 0°C | [Final fast-corner hold](Quartus_Screenshots/Final_Hold_Slack_Fast_0p181ns.png) |
| Unconstrained paths count in final summary | [Timing coverage](Quartus_Screenshots/Final_Unconstrained_Paths_Zero.png) |
| Earlier interactive critical path | [AXI ARREADY path](Quartus_Screenshots/Earlier_Interactive_Critical_Path_ARREADY.png) |
| Earlier clock-only baseline | [Flow](Quartus_Screenshots/Early_Clock_Only_Flow_Baseline.png) / [Fmax](Quartus_Screenshots/Early_Clock_Only_Fmax_Baseline.png) |

The original `.qsf` and final `.sdc` were not archived. An example reconstructed SDC and Quartus project scaffold are included under the synthesis bridge folder but are not the original settings files used to generate the reported numbers. The external timing assumptions are illustrative.

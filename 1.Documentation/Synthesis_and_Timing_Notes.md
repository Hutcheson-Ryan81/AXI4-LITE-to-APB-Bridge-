# Synthesis and timing notes

The purpose of this document is to explain the difference between the early clock-only compilation and the final constrained build. It is not an optimization log showing that a code change improved Fmax.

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

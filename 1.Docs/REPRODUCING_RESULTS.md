# How I tested the bridge

## 1. SystemVerilog simulation

The screenshots show my original VCS runs. After cleanup, the original and revised testbenches produced the same test output in Verilator 5.054.

I used Synopsys VCS in EDA Playground. To run the same tests, select SystemVerilog and copy the four files from [2.Simulation](../2.Simulation/) into these tabs.

| Side | Main tab | Additional tab |
| --- | --- | --- |
| Design | `design.sv` | `APB_interface` |
| Testbench | `testbench.sv` | `APB_slave1` |

Keep the extra tab names exactly as shown, without extensions. The include directives use those names. My run ended with the following message.

`[TB] ALL 17 TEST GROUPS PASSED (includes 40 randomized transactions)`

## 2. Yosys synthesis

I used the Verilog-2005 bridge in [3.Synthesis](../3.Synthesis/) for this step. From that directory, run the following command in OSS CAD Suite.

```sh
yosys -l yosys/synthesis.log -s yosys/run_generic_yosys.ys
```

Compare the check and stat sections with [my original log](../4.Results/yosys_original_console_log.txt).

## 3. Quartus Prime Lite

Open `3.Synthesis/quartus/axi_to_apb_bridge.qpf` and compile for the Cyclone IV E EP4CE115F29C7. Check setup, hold and unconstrained paths in the Timing Analyzer.

I reconstructed the project files and `timing_RECONSTRUCTED.sdc` from my notes. I used a 100 MHz target with example I/O delays and no board pin assignments. The fitter may give different results from [my original screenshots](../4.Results/Quartus/).

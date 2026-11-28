# Reproducing the bridge checks

## 1. EDA Playground (SystemVerilog simulation)

The interface-based test setup is in `2.RTL_Designs_and_FPGA_Projects/SystemVerilog_Interface_Bridge/`.

Use **Synopsys VCS** with SystemVerilog. In the Design side, put `design.sv` in the main tab and add another tab named exactly `APB_interface` (no extension). In the Testbench side, put `testbench.sv` in the main tab and add a tab named exactly `APB_slave1` (no extension). These names matter because the files use the `` `include "APB_interface" `` and `` `include "APB_slave1" `` directives.

The expanded interface-based testbench prints `[TB] ALL 17 TEST GROUPS PASSED (includes 40 randomized transactions)` when it succeeds. The number shown is the source testbench's success condition and the reported VCS result, not a new test executed for this GitHub upload.

## 2. Yosys generic synthesis

The flattened bridge is at `2.RTL_Designs_and_FPGA_Projects/Verilog2005_Synthesis_Bridge/rtl/axi_to_apb_bridge_verilog2005.v`. Open OSS CAD Suite using `start.bat`, change to the `Verilog2005_Synthesis_Bridge` directory, and run:

```bat
yosys -l yosys/synthesis.log -s yosys/run_generic_yosys.ys
```

Check the Yosys `check` and `stat` sections. The historical log of the original run is in `3.EDA_Simulation_and_Synthesis_Evidence/Yosys_Synthesis_Evidence/`.

## 3. Quartus Prime Lite

Under the synthesis bridge directory, open `quartus/axi_to_apb_bridge.qpf` in Quartus. The `.qsf` declares the Cyclone IV E EP4CE115F29C7 device and points to the flattened RTL and the example SDC.

**Important:** this `.qpf/.qsf` and `timing_RECONSTRUCTED.sdc` are a new reproduction scaffold based on the original project notes, not the exact original Quartus project that generated the screenshots. The 100 MHz clock and 2 ns I/O-delay assumptions are illustrative. There is no board-specific pin map. Compilation results can vary with settings and the fitter.

Use the `4.FPGA_Timing_Results/Quartus_Screenshots/` folder to compare the historical screenshots. A rebuilt project is not guaranteed to reproduce the same placement or timing.

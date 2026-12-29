# EDA simulation and synthesis evidence

The repository contains the original Yosys console log used in the bridge project. The interface-based testbench is in the [RTL folder](../2.RTL_Designs_and_FPGA_Projects/SystemVerilog_Interface_Bridge/testbench.sv). It runs 17 test groups, including 40 repeatable randomized transactions. The final message is `[TB] ALL TESTS PASSED`.

The corresponding Verilog-2005 synthesis implementation passed an earlier 12-group test suite. That is not a formal equivalence proof against the interface-based version.

For historical Quartus results and timing screenshots, see [FPGA Timing Results](../4.FPGA_Timing_Results/README.md).

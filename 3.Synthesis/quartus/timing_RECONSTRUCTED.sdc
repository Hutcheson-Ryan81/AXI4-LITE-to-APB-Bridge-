# RECONSTRUCTED FROM THE CONVERSATION, NOT THE ORIGINAL QUARTUS SDC FILE.
# PLEASE COMPARE AGAINST THE ACTUAL FILE BEFORE CLAIMING REPRODUCIBILITY.
# Test device: Cyclone IV E EP4CE115F29C7; target 100 MHz.
# Assumed external max delay 2ns; min delay 0ns. Not board measurements.
create_clock -name clk -period 10.000 [get_ports {clk}]
set data_inputs [get_ports {
 s_axi_awaddr* s_axi_awvalid s_axi_wdata* s_axi_wstrb* s_axi_wvalid
 s_axi_bready s_axi_araddr* s_axi_arvalid s_axi_rready
 prdata* pready pslverr
}]
set data_outputs [get_ports {
 s_axi_awready s_axi_wready s_axi_bresp* s_axi_bvalid
 s_axi_arready s_axi_rdata* s_axi_rresp* s_axi_rvalid
 paddr* pwrite psel penable pwdata* pstrb*
}]
set_input_delay -clock clk -max 2.000 $data_inputs
set_input_delay -clock clk -min 0.000 $data_inputs
set_output_delay -clock clk -max 2.000 $data_outputs
set_output_delay -clock clk -min 0.000 $data_outputs
set_false_path -from [get_ports {rst_n}]
derive_clock_uncertainty

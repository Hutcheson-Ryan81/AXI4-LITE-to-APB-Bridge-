# Reconstructed from my timing notes. The original Quartus file was not saved.
# 100 MHz target with example I/O delays of 0 ns minimum and 2 ns maximum.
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

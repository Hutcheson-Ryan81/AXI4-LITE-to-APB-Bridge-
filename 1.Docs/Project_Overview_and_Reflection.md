# AXI4-Lite to APB Bridge

Project overview and reflection

## Why I chose this project

I wanted to get more comfortable designing state machines, so I chose a project where I could follow a read or write from one bus to another. I built a 32-bit bridge that accepts a request over AXI4-Lite, sends it to an APB peripheral and returns the response.

One of the first questions I had to work through was what to do if the write data arrived before the address. AXI4-Lite allows either one to arrive first. I gave the address and data separate buffers so the bridge could hold on to whichever arrived first while it waited for the other.

## How I tested it

I used a small APB memory so I could write a value through the bridge and read it back. I then started changing the timing of the requests. In one test, I sent the address three cycles before the data. In the next, I reversed the order. I also made the peripheral wait before completing a transfer and checked what happened when the AXI side was slow to accept a response.

My SystemVerilog design passed all 17 test groups in VCS, including 40 randomized transactions. I also made a Verilog-2005 version with separate signals for synthesis. That version passed an earlier set of 12 test groups. I have not formally verified that the two versions are equivalent.

## What I learned from the timing reports

The first time I compiled the bridge in Quartus, I saw a restricted maximum frequency of 188.22 MHz. My target was 100 MHz, so that initially looked like a comfortable margin. When I checked which paths Quartus had analyzed, I found that many of the inputs and outputs had no timing constraints.

With example I/O delays and clock uncertainty included, the final result was 101.52 MHz, with just 0.150 ns of setup margin. The fitted design used 65 logic elements and 112 registers. The difference between the two runs taught me to check which paths the timing report covers before drawing conclusions from the frequency alone. I have yet to test the bridge on a physical board.

## Technology and AI use

I worked on the bridge and testbench and ran the VCS, Yosys, Verilator and Quartus checks myself. I used AI for code examples, debugging suggestions and help writing and formatting the reports. I reviewed the code and checked the results against my own tool runs.

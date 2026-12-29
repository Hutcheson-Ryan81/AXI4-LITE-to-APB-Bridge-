# AXI4-Lite to APB Bridge

Project overview and reflection

## Why I chose this project

I wanted to get more comfortable designing state machines, so I chose a project where I could follow a read or write from one bus to another. I built a 32-bit bridge that accepts a request over AXI4-Lite, sends it to an APB peripheral and returns the response.

For example, what should the bridge do if the data arrives three clocks before the address? On the AXI side, that is a valid write. On the APB side, I need both pieces to start a transfer. I used separate buffers so I could save whichever one arrived first.

## How I tested it

I connected the bridge to a small memory in simulation. Once I could write a word and read it back, I tried sending the address first, sending the data first and delaying the response. I also checked whether the bridge would hold the same address and data while the memory made it wait.

My SystemVerilog design passed all 17 test groups in VCS, including 40 randomized transactions. I also made a Verilog-2005 version with separate signals for synthesis. That version passed an earlier set of 12 test groups. I have not formally verified that the two versions are equivalent.

## What I learned from the timing reports

The first time I compiled the bridge in Quartus, I saw a restricted maximum frequency of 188.22 MHz. My target was 100 MHz, so that initially looked like a comfortable margin. When I checked which paths Quartus had analyzed, I found that many of the inputs and outputs had no timing constraints.

Once I added example input and output delays and clock uncertainty, the reported frequency was 101.52 MHz. I met my goal by just 0.150 ns on setup. Now the first thing I would check in a timing report is which paths the tool actually analyzed. I have yet to test the bridge on a board.

I used AI for code examples, debugging, testbench cleanup and editing. I checked the results against my own tool runs.

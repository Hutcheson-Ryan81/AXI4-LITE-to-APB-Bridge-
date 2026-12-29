`timescale 1ns/1ps

`include "APB_slave1"

module tb_axi_to_apb;

    // Test configuration
    localparam int ADDR_WIDTH = 32;
    localparam int DATA_WIDTH = 32;
    localparam int DEPTH      = 32;

    logic clk;
    logic rst_n;

    // AXI write-address
    logic [ADDR_WIDTH-1:0] s_axi_awaddr;
    logic                  s_axi_awvalid;
    logic                  s_axi_awready;

    // AXI write-data
    logic [DATA_WIDTH-1:0]     s_axi_wdata;
    logic [(DATA_WIDTH/8)-1:0] s_axi_wstrb;
    logic                      s_axi_wvalid;
    logic                      s_axi_wready;

    // AXI write-response
    logic [1:0] s_axi_bresp;
    logic       s_axi_bvalid;
    logic       s_axi_bready;

    // AXI read-address
    logic [ADDR_WIDTH-1:0] s_axi_araddr;
    logic                  s_axi_arvalid;
    logic                  s_axi_arready;

    // AXI read-data
    logic [DATA_WIDTH-1:0] s_axi_rdata;
    logic [1:0]            s_axi_rresp;
    logic                  s_axi_rvalid;
    logic                  s_axi_rready;

    int failures;
    logic [DATA_WIDTH-1:0] reference_mem [0:DEPTH-1];
    int current_wait_cycles;
    int last_wait_cycles;

    // Bundles the APB signals between the bridge and memory slave.
    apb_interface #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) apb_bus_inst (
        .PCLK    (clk),
        .PRESETn (rst_n)
    );

    // Device under test: AXI4-Lite slave to APB master bridge.
    axi_to_apb_bridge #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) u_bridge (
        .clk           (clk),
        .rst_n         (rst_n),
        .s_axi_awaddr  (s_axi_awaddr),
        .s_axi_awvalid (s_axi_awvalid),
        .s_axi_awready (s_axi_awready),
        .s_axi_wdata   (s_axi_wdata),
        .s_axi_wstrb   (s_axi_wstrb),
        .s_axi_wvalid  (s_axi_wvalid),
        .s_axi_wready  (s_axi_wready),
        .s_axi_bresp   (s_axi_bresp),
        .s_axi_bvalid  (s_axi_bvalid),
        .s_axi_bready  (s_axi_bready),
        .s_axi_araddr  (s_axi_araddr),
        .s_axi_arvalid (s_axi_arvalid),
        .s_axi_arready (s_axi_arready),
        .s_axi_rdata   (s_axi_rdata),
        .s_axi_rresp   (s_axi_rresp),
        .s_axi_rvalid  (s_axi_rvalid),
        .s_axi_rready  (s_axi_rready),
        .apb_bus       (apb_bus_inst.bridge_mp)
    );

    // APB memory peripheral used as the bridge's test target.
    apb_slave #(
        .ADDR_WIDTH (ADDR_WIDTH),
        .DATA_WIDTH (DATA_WIDTH),
        .DEPTH      (DEPTH),
        .RESET_VALUE(32'hDEADBEEF),
        .WAIT_CYCLES(4)
    ) u_apb_slave (
        .apb_bus (apb_bus_inst.slave_mp)
    );

    initial begin
        clk = 1'b0;
    end

    always #5 clk = ~clk;

    // Drive on falling edges and check handshakes on rising edges.
    task automatic send_write_address(
        input logic [ADDR_WIDTH-1:0] address,
        input int delay_cycles
    );
        repeat (delay_cycles) @(posedge clk);
        @(negedge clk);
        s_axi_awaddr  = address;
        s_axi_awvalid = 1'b1;

        do begin
            @(posedge clk);
        end while (!s_axi_awready);

        @(negedge clk);
        s_axi_awvalid = 1'b0;
    endtask

    task automatic send_write_data(
        input logic [DATA_WIDTH-1:0] data,
        input logic [(DATA_WIDTH/8)-1:0] strobe,
        input int delay_cycles
    );
        repeat (delay_cycles) @(posedge clk);
        @(negedge clk);
        s_axi_wdata  = data;
        s_axi_wstrb  = strobe;
        s_axi_wvalid = 1'b1;

        do begin
            @(posedge clk);
        end while (!s_axi_wready);

        @(negedge clk);
        s_axi_wvalid = 1'b0;
    endtask

    task automatic axi_write(
        input logic [ADDR_WIDTH-1:0] address,
        input logic [DATA_WIDTH-1:0] data,
        input logic [(DATA_WIDTH/8)-1:0] strobe,
        input int aw_delay,
        input int w_delay,
        output logic [1:0] response
    );
        // Delay the address and data independently.
        fork
            send_write_address(address, aw_delay);
            send_write_data(data, strobe, w_delay);
        join

        @(negedge clk);
        s_axi_bready = 1'b1;

        do begin
            @(posedge clk);
        end while (!s_axi_bvalid);

        response = s_axi_bresp;

        @(negedge clk);
        s_axi_bready = 1'b0;
    endtask

    task automatic check_write(
        input logic [ADDR_WIDTH-1:0] address,
        input logic [DATA_WIDTH-1:0] data,
        input logic [(DATA_WIDTH/8)-1:0] strobe,
        input int aw_delay,
        input int w_delay,
        input logic [1:0] expected_response
    );
        logic [1:0] response;
        axi_write(address, data, strobe, aw_delay, w_delay, response);
        if (response !== expected_response) begin
            $error("Write to %h expected %b, got %b", address, expected_response, response);
            failures++;
        end
    endtask

    task automatic axi_read(
        input  logic [ADDR_WIDTH-1:0] address,
        output logic [DATA_WIDTH-1:0] data,
        output logic [1:0] response
    );
        @(negedge clk);
        s_axi_araddr  = address;
        s_axi_arvalid = 1'b1;

        do begin
            @(posedge clk);
        end while (!s_axi_arready);

        @(negedge clk);
        s_axi_arvalid = 1'b0;
        s_axi_rready  = 1'b1;

        do begin
            @(posedge clk);
        end while (!s_axi_rvalid);

        data     = s_axi_rdata;
        response = s_axi_rresp;

        @(negedge clk);
        s_axi_rready = 1'b0;
    endtask

    task automatic check_read(
        input logic [ADDR_WIDTH-1:0] address,
        input logic [DATA_WIDTH-1:0] expected_data,
        input logic [1:0] expected_response
    );
        logic [DATA_WIDTH-1:0] received_data;
        logic [1:0]            received_response;

        axi_read(address, received_data, received_response);

        if (
            received_data !== expected_data ||
            received_response !== expected_response
        ) begin
            $error(
                "Read check failed: address=%h expected_data=%h actual_data=%h expected_resp=%b actual_resp=%b",
                address,
                expected_data,
                received_data,
                expected_response,
                received_response
            );
            failures++;
        end else begin
            $display(
                "[PASS] address=%h data=%h response=%b",
                address,
                received_data,
                received_response
            );
        end
    endtask

    // Stop if a handshake never finishes.
    initial begin
        repeat (15000) @(posedge clk);
        $fatal(1, "[TB] TIMEOUT: protocol handshake or test did not finish");
    end

    // APB signals must stay stable while the peripheral waits.
    logic apb_wait_previous_cycle;
    logic [ADDR_WIDTH-1:0] held_paddr;
    logic [DATA_WIDTH-1:0] held_pwdata;
    logic [(DATA_WIDTH/8)-1:0] held_pstrb;
    logic held_pwrite;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            apb_wait_previous_cycle <= 1'b0;
            held_paddr <= '0;
            held_pwdata <= '0;
            held_pstrb <= '0;
            held_pwrite <= 1'b0;
        end else begin
            if (apb_bus_inst.penable && !apb_bus_inst.psel)
                $fatal(1, "[APB] PENABLE asserted without PSEL");

            if (apb_bus_inst.psel && !apb_bus_inst.pwrite &&
                apb_bus_inst.pstrb !== '0)
                $fatal(1, "[APB] PSTRB must be zero during read transfers");

            if (apb_wait_previous_cycle) begin
                if (!apb_bus_inst.psel || !apb_bus_inst.penable ||
                    apb_bus_inst.paddr  !== held_paddr ||
                    apb_bus_inst.pwrite !== held_pwrite ||
                    apb_bus_inst.pwdata !== held_pwdata ||
                    apb_bus_inst.pstrb  !== held_pstrb)
                    $fatal(1, "[APB] Control/address/data changed during wait state");
            end

            apb_wait_previous_cycle <= apb_bus_inst.psel &&
                                       apb_bus_inst.penable &&
                                       !apb_bus_inst.pready;
            if (apb_bus_inst.psel && apb_bus_inst.penable &&
                !apb_bus_inst.pready) begin
                held_paddr  <= apb_bus_inst.paddr;
                held_pwdata <= apb_bus_inst.pwdata;
                held_pstrb  <= apb_bus_inst.pstrb;
                held_pwrite <= apb_bus_inst.pwrite;
            end
        end
    end

    // Number of APB access cycles spent waiting for PREADY.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_wait_cycles = 0;
            last_wait_cycles    = 0;
        end else if (!apb_bus_inst.psel) begin
            current_wait_cycles = 0;
        end else if (apb_bus_inst.penable && !apb_bus_inst.pready) begin
            current_wait_cycles = current_wait_cycles + 1;
        end else if (apb_bus_inst.penable && apb_bus_inst.pready) begin
            last_wait_cycles    = current_wait_cycles;
            current_wait_cycles = 0;
        end
    end

    // Memory reference model used only in the randomized test phase.
    // Data is updated byte-by-byte using the AXI write strobe.
    task automatic model_write(
        input int index,
        input logic [31:0] data,
        input logic [3:0] strb
    );
        for (int b = 0; b < 4; b++) begin
            if (strb[b])
                reference_mem[index][8*b +: 8] = data[8*b +: 8];
        end
    endtask

    initial begin
        logic [1:0] write_response;
        logic [31:0] random_state;
        logic [31:0] random_data;
        logic [3:0] random_strobe;
        int index;
        int aw_delay;
        int w_delay;

        rst_n         = 1'b0;
        s_axi_awaddr  = '0;
        s_axi_awvalid = 1'b0;
        s_axi_wdata   = '0;
        s_axi_wstrb   = '0;
        s_axi_wvalid  = 1'b0;
        s_axi_bready  = 1'b0;
        s_axi_araddr  = '0;
        s_axi_arvalid = 1'b0;
        s_axi_rready  = 1'b0;
        failures      = 0;

        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;

        $display("[TB] Test 1: simultaneous AXI write channels");
        check_write(32'h0000_0004, 32'hAAAA_BBBB, 4'b1111, 0, 0, 2'b00);
        check_read(32'h0000_0004, 32'hAAAA_BBBB, 2'b00);

        $display("[TB] Test 2: write address arrives before write data");
        check_write(32'h0000_0008, 32'h1234_5678, 4'b1111, 0, 3, 2'b00);
        check_read(32'h0000_0008, 32'h1234_5678, 2'b00);

        $display("[TB] Test 3: write data arrives before write address");
        check_write(32'h0000_000C, 32'hCAFE_BABE, 4'b1111, 3, 0, 2'b00);
        check_read(32'h0000_000C, 32'hCAFE_BABE, 2'b00);

        $display("[TB] Test 4: byte-strobe write");
        // Update bytes 0 and 2 of DEADBEEF. The other two bytes stay the same.
        check_write(32'h0000_0010, 32'h1122_3344, 4'b0101, 0, 0, 2'b00);
        check_read(32'h0000_0010, 32'hDE22_BE44, 2'b00);

        // Word 31 starts at 0x7C. The next word is outside the memory.
        $display("[TB] Test 5: out-of-range read");
        check_read(32'h0000_0080, 32'h0000_0000, 2'b10);

        $display("[TB] Test 6: last valid memory word");
        check_write(32'h0000_007C, 32'hFEED_FACE, 4'b1111, 0, 0, 2'b00);
        check_read(32'h0000_007C, 32'hFEED_FACE, 2'b00);

        $display("[TB] Test 7: misaligned read");
        check_read(32'h0000_0005, 32'h0000_0000, 2'b10);

        $display("[TB] Test 8: misaligned write does not alter memory");
        check_write(32'h0000_0006, 32'h1111_2222, 4'b1111, 0, 0, 2'b10);
        check_read(32'h0000_0004, 32'hAAAA_BBBB, 2'b00);

        $display("[TB] Test 9: out-of-range write");
        check_write(32'h0000_0080, 32'hABCD_EF00, 4'b1111, 0, 0, 2'b10);

        $display("[TB] Test 10: zero write strobe");
        check_write(32'h0000_0008, 32'hFFFF_0000, 4'b0000, 0, 0, 2'b00);
        check_read(32'h0000_0008, 32'h1234_5678, 2'b00);

        $display("[TB] Test 11: write response backpressure");
        fork
            send_write_address(32'h0000_0018, 0);
            send_write_data(32'h1357_2468, 4'b1111, 0);
        join
        wait (s_axi_bvalid === 1'b1);
        repeat (3) begin
            @(negedge clk);
            if (s_axi_bvalid !== 1'b1 || s_axi_bresp !== 2'b00) begin
                $error("Test 11: BVALID/BRESP not held under backpressure");
                failures++;
            end
        end
        s_axi_bready = 1'b1;
        @(posedge clk);
        @(negedge clk);
        s_axi_bready = 1'b0;
        check_read(32'h0000_0018, 32'h1357_2468, 2'b00);

        $display("[TB] Test 12: read response backpressure");
        @(negedge clk);
        s_axi_araddr  = 32'h0000_0018;
        s_axi_arvalid = 1'b1;
        do begin
            @(posedge clk);
        end while (!s_axi_arready);
        @(negedge clk);
        s_axi_arvalid = 1'b0;
        wait (s_axi_rvalid === 1'b1);
        repeat (3) begin
            @(negedge clk);
            if (s_axi_rvalid !== 1'b1 ||
                s_axi_rresp !== 2'b00 ||
                s_axi_rdata !== 32'h1357_2468) begin
                $error("Test 12: RVALID/RRESP/RDATA not held under backpressure");
                failures++;
            end
        end
        s_axi_rready = 1'b1;
        @(posedge clk);
        @(negedge clk);
        s_axi_rready = 1'b0;

        $display("[TB] Test 13: reset during an APB access");
        fork
            send_write_address(32'h0000_0014, 0);
            send_write_data(32'hA5A5_5A5A, 4'hF, 0);
        join
        wait (apb_bus_inst.psel && apb_bus_inst.penable && !apb_bus_inst.pready);
        @(negedge clk);
        rst_n = 1'b0;
        #1;
        if (s_axi_bvalid !== 1'b0 || s_axi_rvalid !== 1'b0 ||
            apb_bus_inst.psel !== 1'b0 || apb_bus_inst.penable !== 1'b0) begin
            $error("Test 13: bridge did not abandon transfer on reset");
            failures++;
        end
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);
        check_read(32'h0000_0014, 32'hDEAD_BEEF, 2'b00);

        // Reinitialize scoreboard after reset cleared the APB model's memory.
        for (int i = 0; i < DEPTH; i++)
            reference_mem[i] = 32'hDEAD_BEEF;

        $display("[TB] Test 14: simultaneous read and write requests");
        @(negedge clk);
        s_axi_awaddr  = 32'h0000_0020;
        s_axi_wdata   = 32'hD00D_F00D;
        s_axi_wstrb   = 4'hF;
        s_axi_araddr  = 32'h0000_0024;
        s_axi_awvalid = 1'b1;
        s_axi_wvalid  = 1'b1;
        s_axi_arvalid = 1'b1;
        #1;
        if (s_axi_arready !== 1'b0 ||
            s_axi_awready !== 1'b1 || s_axi_wready !== 1'b1) begin
            $error("Test 14: invalid simultaneous-request arbitration");
            failures++;
        end
        @(posedge clk);
        @(negedge clk);
        s_axi_awvalid = 1'b0;
        s_axi_wvalid  = 1'b0;
        wait (s_axi_bvalid === 1'b1);
        @(negedge clk);
        if (s_axi_arready !== 1'b0 || s_axi_bresp !== 2'b00) begin
            $error("Test 14: ARREADY during pending write response, or bad BRESP");
            failures++;
        end
        s_axi_bready = 1'b1;
        @(posedge clk);
        @(negedge clk);
        s_axi_bready = 1'b0;
        if (s_axi_arready !== 1'b1) begin
            $error("Test 14: waiting read was not granted after completed write");
            failures++;
        end
        @(posedge clk);
        @(negedge clk);
        s_axi_arvalid = 1'b0;
        s_axi_rready  = 1'b1;
        do begin
            @(posedge clk);
        end while (!s_axi_rvalid);
        if (s_axi_rresp !== 2'b00 || s_axi_rdata !== 32'hDEAD_BEEF) begin
            $error("Test 14: wrong pending read result: %h %b",
                   s_axi_rdata, s_axi_rresp);
            failures++;
        end
        @(negedge clk);
        s_axi_rready = 1'b0;
        reference_mem[8] = 32'hD00D_F00D;
        check_read(32'h0000_0020, 32'hD00D_F00D, 2'b00);

        $display("[TB] Test 15: successive write/read transactions");
        for (int k = 0; k < 8; k++) begin
            random_data = 32'hB100_0000 + k;
            axi_write(32'h0000_0030 + (4*k), random_data, 4'hF,
                      0, 0, write_response);
            if (write_response !== 2'b00) begin
                $error("Test 15: write response error at iteration %0d", k);
                failures++;
            end
            reference_mem[12+k] = random_data;
            check_read(32'h0000_0030 + (4*k), random_data, 2'b00);
        end

        $display("[TB] Test 16: extended APB wait-state holding");
        axi_write(32'h0000_0028, 32'h55AA_12EF, 4'hF, 0, 0,
                  write_response);
        if (write_response !== 2'b00 || last_wait_cycles < 4) begin
            $error("Test 16: expected OKAY and >=4 APB wait cycles; got response %b wait %0d",
                   write_response, last_wait_cycles);
            failures++;
        end
        reference_mem[10] = 32'h55AA_12EF;
        check_read(32'h0000_0028, reference_mem[10], 2'b00);

        $display("[TB] Test 17: 40 randomized reference-model transactions");
        // Keep the seed fixed so a failing sequence can be replayed.
        random_state = 32'h734A_2C19;
        for (int n = 0; n < 40; n++) begin
            random_state = random_state * 32'd1664525 + 32'd1013904223;
            index = (random_state >> 8) % DEPTH;
            random_state = random_state * 32'd1664525 + 32'd1013904223;
            random_data = random_state;
            random_state = random_state * 32'd1664525 + 32'd1013904223;
            random_strobe = random_state[7:4];
            aw_delay = random_state[9:8] % 3;
            w_delay = random_state[11:10] % 3;
            if (random_state[12]) begin
                axi_write(index*4, random_data, random_strobe,
                          aw_delay, w_delay, write_response);
                if (write_response !== 2'b00) begin
                    $error("Test 17: write %0d failed index=%0d", n, index);
                    failures++;
                end
                model_write(index, random_data, random_strobe);
            end
            check_read(index*4, reference_mem[index], 2'b00);
        end

        if (failures == 0) begin
            $display("[TB] ALL 17 TEST GROUPS PASSED (includes 40 randomized transactions)");
        end else begin
            $fatal(1, "[TB] %0d test(s) failed", failures);
        end

        #20;
        $finish;
    end

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0);
    end

endmodule

// AXI4-Lite to APB bridge verification: 17 directed test groups plus
// 40 deterministic randomized transactions and protocol monitors.
// VCS: uses APB_interface, upgraded APB_slave1, and existing bridge wrapper.
// Not simulator-executed by ChatGPT; run in EDA Playground and inspect log.

// Code your testbench here
// or browse Examples

`timescale 1ns/1ps

`include "APB_slave1"

// Extended directed-verification version for the EDA Playground project.

module tb_axi_to_apb;

    // Test configuration
    localparam int ADDR_WIDTH = 32; // Address size in bits
    localparam int DATA_WIDTH = 32; // Data-word size in bits
    localparam int DEPTH      = 32; // Number of APB memory words

    logic clk;   // Simulation clock
    logic rst_n; // Active-low reset

    // AXI write-address channel: the TB drives address/valid.
    logic [ADDR_WIDTH-1:0] s_axi_awaddr;  // Write byte address
    logic                  s_axi_awvalid; // Address is valid
    logic                  s_axi_awready; // Bridge accepts address

    // AXI write-data channel: the TB drives data/strobe/valid.
    logic [DATA_WIDTH-1:0]     s_axi_wdata;  // Data being written
    logic [(DATA_WIDTH/8)-1:0] s_axi_wstrb;  // One enable per byte
    logic                      s_axi_wvalid; // Write data is valid
    logic                      s_axi_wready; // Bridge accepts data

    // AXI write-response channel: the bridge drives response/valid.
    logic [1:0] s_axi_bresp;  // 00=OKAY, 10=SLVERR
    logic       s_axi_bvalid; // Write response is valid
    logic       s_axi_bready; // TB accepts response

    // AXI read-address channel: the TB drives address/valid.
    logic [ADDR_WIDTH-1:0] s_axi_araddr;  // Read byte address
    logic                  s_axi_arvalid; // Read address is valid
    logic                  s_axi_arready; // Bridge accepts address

    // AXI read-data channel: the bridge drives data/response/valid.
    logic [DATA_WIDTH-1:0] s_axi_rdata;  // Data returned by bridge
    logic [1:0]            s_axi_rresp;  // 00=OKAY, 10=SLVERR
    logic                  s_axi_rvalid; // Read result is valid
    logic                  s_axi_rready; // TB accepts read result

    int failures; // Number of failed self-checks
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

    // A task is a reusable timed procedure. "automatic" gives every call its
    // own arguments/local variables, which is important for parallel calls.
    // In each do...while loop, begin/end groups the statements and the loop
    // runs once before checking whether it must repeat.
    task automatic send_write_address(
        input logic [ADDR_WIDTH-1:0] address, // Address to send
        input int delay_cycles                // Cycles before sending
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
        input logic [DATA_WIDTH-1:0] data,        // Value to write
        input logic [(DATA_WIDTH/8)-1:0] strobe,  // Bytes to write
        input int delay_cycles                   // Cycles before sending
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
        input logic [ADDR_WIDTH-1:0] address,     // Destination address
        input logic [DATA_WIDTH-1:0] data,        // Value to write
        input logic [(DATA_WIDTH/8)-1:0] strobe,  // Bytes to write
        input int aw_delay,                       // Address delay
        input int w_delay,                        // Data delay
        output logic [1:0] response               // Returned AXI status
    );
        // Run address and data tasks in parallel; join waits for both to end.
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

    task automatic axi_read(
        input  logic [ADDR_WIDTH-1:0] address, // Address to read
        output logic [DATA_WIDTH-1:0] data,    // Returned read data
        output logic [1:0] response            // Returned AXI status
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
        input logic [ADDR_WIDTH-1:0] address,      // Address to test
        input logic [DATA_WIDTH-1:0] expected_data, // Expected value
        input logic [1:0] expected_response         // Expected status
    );
        logic [DATA_WIDTH-1:0] received_data;     // Actual read value
        logic [1:0]            received_response; // Actual read status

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

    // Simulation-wide watchdog: report deadlocks rather than hanging indefinitely.
    initial begin
        repeat (15000) @(posedge clk);
        $fatal(1, "[TB] TIMEOUT: protocol handshake or test did not finish");
    end

    // Basic APB protocol monitors. These intentionally check the bridge at
    // every clock, not only when checking readback data.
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
        logic [1:0] write_response; // Status returned by axi_write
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

        // Test 1: AW and W arrive together.
        $display("[TB] Test 1: simultaneous AXI write channels");
        axi_write(32'h0000_0004, 32'hAAAA_BBBB, 4'b1111, 0, 0,
                  write_response);
        if (write_response !== 2'b00) begin
            $error("Test 1 write response was %b", write_response);
            failures++;
        end
        check_read(32'h0000_0004, 32'hAAAA_BBBB, 2'b00);

        // Test 2: AW arrives three cycles before W.
        $display("[TB] Test 2: write address arrives before write data");
        axi_write(32'h0000_0008, 32'h1234_5678, 4'b1111, 0, 3,
                  write_response);
        if (write_response !== 2'b00) begin
            $error("Test 2 write response was %b", write_response);
            failures++;
        end
        check_read(32'h0000_0008, 32'h1234_5678, 2'b00);

        // Test 3: W arrives three cycles before AW.
        $display("[TB] Test 3: write data arrives before write address");
        axi_write(32'h0000_000C, 32'hCAFE_BABE, 4'b1111, 3, 0,
                  write_response);
        if (write_response !== 2'b00) begin
            $error("Test 3 write response was %b", write_response);
            failures++;
        end
        check_read(32'h0000_000C, 32'hCAFE_BABE, 2'b00);

        // Test 4: only byte lanes 0 and 2 are written. The original reset
        // value is DEADBEEF, producing DE22BE44 after the partial write.
        $display("[TB] Test 4: byte-strobe write");
        axi_write(32'h0000_0010, 32'h1122_3344, 4'b0101, 0, 0,
                  write_response);
        if (write_response !== 2'b00) begin
            $error("Test 4 write response was %b", write_response);
            failures++;
        end
        check_read(32'h0000_0010, 32'hDE22_BE44, 2'b00);

        // DEPTH=32 makes 0x7C the final valid address. 0x80 must return
        // AXI SLVERR, which is response 2'b10.
        $display("[TB] Test 5: out-of-range read");
        check_read(32'h0000_0080, 32'h0000_0000, 2'b10);

        // Test 6: final legal word boundary (32 words x 4 bytes).
        $display("[TB] Test 6: last valid memory word");
        axi_write(32'h0000_007C, 32'hFEED_FACE, 4'b1111, 0, 0,
                  write_response);
        if (write_response !== 2'b00) begin
            $error("Test 6 expected OKAY; got %b", write_response);
            failures++;
        end
        check_read(32'h0000_007C, 32'hFEED_FACE, 2'b00);

        // Test 7: misaligned read must raise SLVERR.
        $display("[TB] Test 7: misaligned read");
        check_read(32'h0000_0005, 32'h0000_0000, 2'b10);

        // Test 8: misaligned write must fail without changing the memory.
        $display("[TB] Test 8: misaligned write does not alter memory");
        axi_write(32'h0000_0006, 32'h1111_2222, 4'b1111, 0, 0,
                  write_response);
        if (write_response !== 2'b10) begin
            $error("Test 8 expected SLVERR; got %b", write_response);
            failures++;
        end
        check_read(32'h0000_0004, 32'hAAAA_BBBB, 2'b00);

        // Test 9: out-of-range write must return SLVERR.
        $display("[TB] Test 9: out-of-range write");
        axi_write(32'h0000_0080, 32'hABCD_EF00, 4'b1111, 0, 0,
                  write_response);
        if (write_response !== 2'b10) begin
            $error("Test 9 expected SLVERR; got %b", write_response);
            failures++;
        end

        // Test 10: no byte lanes enabled; prior data should remain unchanged.
        $display("[TB] Test 10: zero write strobe");
        axi_write(32'h0000_0008, 32'hFFFF_0000, 4'b0000, 0, 0,
                  write_response);
        if (write_response !== 2'b00) begin
            $error("Test 10 expected OKAY; got %b", write_response);
            failures++;
        end
        check_read(32'h0000_0008, 32'h1234_5678, 2'b00);

        // Test 11: write-response backpressure. BVALID/BRESP must remain
        // stable when the master deliberately holds BREADY low.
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

        // Test 12: read-data backpressure. RVALID/RDATA/RRESP must remain
        // stable when the master deliberately holds RREADY low.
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

        // Test 13: reset interrupts a write during a stalled APB access.
        // We must see no stale AXI response after reset. The test peripheral
        // also resets its memory when PRESETn is asserted.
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

        // Test 14: AW, W and AR are simultaneously asserted. Write priority
        // must suppress ARREADY until the write response has been accepted.
        // Keep ARVALID asserted: legal AXI backpressure behavior.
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
        @(posedge clk); // AW and W are accepted; AR must not be accepted.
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
        @(posedge clk); // Consume B response.
        @(negedge clk);
        s_axi_bready = 1'b0;
        if (s_axi_arready !== 1'b1) begin
            $error("Test 14: waiting read was not granted after completed write");
            failures++;
        end
        @(posedge clk); // Pending read address is accepted.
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

        // Test 15: several successive write/read exchanges. These are
        // sequential transactions; the bridge is single-outstanding.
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

        // Test 16: the replacement APB slave inserts four wait cycles.
        // The existing APB monitor checks that bus controls remain stable.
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

        // Test 17: deterministic pseudo-randomized valid read/write traffic.
        // A separate software reference memory is updated using WSTRB.
        // Every operation is checked independently against this model.
        $display("[TB] Test 17: 40 randomized reference-model transactions");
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
                check_read(index*4, reference_mem[index], 2'b00);
            end else begin
                check_read(index*4, reference_mem[index], 2'b00);
            end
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

// This module acts as a protocol converter that bridges a high-performance AXI4-Lite bus slave interface to a simpler APB peripheral bus master interface. When an external CPU initiates a transaction, the module captures the incoming AXI address and write data inside internal registers during its IDLE_S state. It then uses a finite state machine to manage the synchronous, multi-cycle APB handshake, stepping through a SETUP_S phase to assert the peripheral select line (psel), an ACC_S access phase to drive the enable signal (penable) until the sensor or peripheral responds with pready, and a final notification phase (NOTE_S) to return status data and complete the transaction back to the CPU.



// Code your design here
`timescale 1ns/1ps

`include "APB_interface"

// AXI4-Lite slave to APB master protocol bridge.
//
// The bridge accepts one AXI4-Lite transaction at a time. AXI write-address
// and write-data channels are buffered independently because AXI does not
// require AWVALID and WVALID to arrive in the same cycle.
module axi_to_apb_bridge #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
) (
    input logic clk,
    input logic rst_n,

    // AXI4-Lite write-address channel
    input  logic [ADDR_WIDTH-1:0] s_axi_awaddr,
    input  logic                  s_axi_awvalid,
    output logic                  s_axi_awready,

    // AXI4-Lite write-data channel
    input  logic [DATA_WIDTH-1:0]     s_axi_wdata,
    input  logic [(DATA_WIDTH/8)-1:0] s_axi_wstrb,
    input  logic                      s_axi_wvalid,
    output logic                      s_axi_wready,

    // AXI4-Lite write-response channel
    output logic [1:0] s_axi_bresp,
    output logic       s_axi_bvalid,
    input  logic       s_axi_bready,

    // AXI4-Lite read-address channel
    input  logic [ADDR_WIDTH-1:0] s_axi_araddr,
    input  logic                  s_axi_arvalid,
    output logic                  s_axi_arready,

    // AXI4-Lite read-data channel
    output logic [DATA_WIDTH-1:0] s_axi_rdata,
    output logic [1:0]            s_axi_rresp,
    output logic                  s_axi_rvalid,
    input  logic                  s_axi_rready,

    // APB master connection
    apb_interface.bridge_mp apb_bus
);

    typedef enum logic [1:0] {
        IDLE_S,
        SETUP_S,
        ACCESS_S,
        RESP_S
    } state_t;

    state_t current_state;
    state_t next_state;

    logic [ADDR_WIDTH-1:0]     reg_addr;
    logic [DATA_WIDTH-1:0]     reg_wdata;
    logic [(DATA_WIDTH/8)-1:0] reg_wstrb;
    logic [DATA_WIDTH-1:0]     reg_rdata;
    logic                      reg_write_op;
    logic                      reg_error;

    logic aw_pending;
    logic w_pending;

    logic aw_handshake;
    logic w_handshake;
    logic ar_handshake;
    logic write_request_complete;

    assign aw_handshake = s_axi_awvalid && s_axi_awready;
    assign w_handshake  = s_axi_wvalid  && s_axi_wready;
    assign ar_handshake = s_axi_arvalid && s_axi_arready;

    // A write can start after both independent write channels have completed.
    assign write_request_complete =
        (aw_pending || aw_handshake) &&
        (w_pending  || w_handshake);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_state <= IDLE_S;
        end else begin
            current_state <= next_state;
        end
    end

    always_comb begin
        next_state = current_state;

        case (current_state)
            IDLE_S: begin
                if (write_request_complete || ar_handshake) begin
                    next_state = SETUP_S;
                end
            end

            SETUP_S: begin
                next_state = ACCESS_S;
            end

            ACCESS_S: begin
                if (apb_bus.pready) begin
                    next_state = RESP_S;
                end
            end

            RESP_S: begin
                if (reg_write_op && s_axi_bready) begin
                    next_state = IDLE_S;
                end else if (!reg_write_op && s_axi_rready) begin
                    next_state = IDLE_S;
                end
            end

            default: begin
                next_state = IDLE_S;
            end
        endcase
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            reg_addr     <= '0;
            reg_wdata    <= '0;
            reg_wstrb    <= '0;
            reg_rdata    <= '0;
            reg_write_op <= 1'b0;
            reg_error    <= 1'b0;
            aw_pending   <= 1'b0;
            w_pending    <= 1'b0;
        end else begin
            if (current_state == IDLE_S) begin
                // Capture the two AXI write channels independently.
                if (aw_handshake) begin
                    reg_addr <= s_axi_awaddr;
                end

                if (w_handshake) begin
                    reg_wdata <= s_axi_wdata;
                    reg_wstrb <= s_axi_wstrb;
                end

                if (write_request_complete) begin
                    reg_write_op <= 1'b1;
                    reg_error    <= 1'b0;
                    aw_pending   <= 1'b0;
                    w_pending    <= 1'b0;
                end else begin
                    if (aw_handshake) begin
                        aw_pending <= 1'b1;
                    end

                    if (w_handshake) begin
                        w_pending <= 1'b1;
                    end
                end

                if (ar_handshake) begin
                    reg_addr     <= s_axi_araddr;
                    reg_write_op <= 1'b0;
                    reg_error    <= 1'b0;
                end
            end

            if (current_state == ACCESS_S && apb_bus.pready) begin
                reg_error <= apb_bus.pslverr;

                if (!reg_write_op) begin
                    reg_rdata <= apb_bus.prdata;
                end
            end
        end
    end

    // Only one AXI transaction is accepted at a time. A partially received
    // write is completed before a read is accepted.
    assign s_axi_awready = (current_state == IDLE_S) && !aw_pending;
    assign s_axi_wready  = (current_state == IDLE_S) && !w_pending;

    // Writes receive priority if either write channel is pending or currently
    // presenting VALID. This prevents a read and write from being accepted in
    // the same cycle.
    assign s_axi_arready =
        (current_state == IDLE_S) &&
        !aw_pending &&
        !w_pending &&
        !s_axi_awvalid &&
        !s_axi_wvalid;

    assign s_axi_bresp     = reg_error ? 2'b10 : 2'b00;
    assign s_axi_bvalid    = (current_state == RESP_S) && reg_write_op;

    assign s_axi_rdata     = reg_rdata;
    assign s_axi_rresp     = reg_error ? 2'b10 : 2'b00;
    assign s_axi_rvalid    = (current_state == RESP_S) && !reg_write_op;

    assign apb_bus.paddr   = reg_addr;
    assign apb_bus.pwdata  = reg_wdata;
    assign apb_bus.pstrb   = reg_write_op ? reg_wstrb : '0;
    assign apb_bus.pwrite  = reg_write_op;
    assign apb_bus.psel    = (current_state == SETUP_S) || (current_state == ACCESS_S);
    assign apb_bus.penable = (current_state == ACCESS_S);

endmodule

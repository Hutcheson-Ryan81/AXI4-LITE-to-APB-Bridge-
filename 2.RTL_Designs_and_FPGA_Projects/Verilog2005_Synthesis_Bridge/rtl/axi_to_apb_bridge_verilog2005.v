`timescale 1ns/1ps

// AXI4-Lite slave to APB master bridge, Verilog-2005 compatible.
// Synthesis-only variant of the user's SystemVerilog bridge:
//   - APB interface flattened to individual ports
//   - SystemVerilog types/FSM syntax rewritten in Verilog-2005
//   - PSTRB driven to zero during APB reads
// Use the original SystemVerilog version for simulation and verification.
module axi_to_apb_bridge #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
) (
    input  wire                       clk,
    input  wire                       rst_n,

    // AXI4-Lite write address
    input  wire [ADDR_WIDTH-1:0]      s_axi_awaddr,
    input  wire                       s_axi_awvalid,
    output wire                       s_axi_awready,

    // AXI4-Lite write data
    input  wire [DATA_WIDTH-1:0]      s_axi_wdata,
    input  wire [(DATA_WIDTH/8)-1:0]  s_axi_wstrb,
    input  wire                       s_axi_wvalid,
    output wire                       s_axi_wready,

    // AXI4-Lite write response
    output wire [1:0]                 s_axi_bresp,
    output wire                       s_axi_bvalid,
    input  wire                       s_axi_bready,

    // AXI4-Lite read address
    input  wire [ADDR_WIDTH-1:0]      s_axi_araddr,
    input  wire                       s_axi_arvalid,
    output wire                       s_axi_arready,

    // AXI4-Lite read data
    output wire [DATA_WIDTH-1:0]      s_axi_rdata,
    output wire [1:0]                 s_axi_rresp,
    output wire                       s_axi_rvalid,
    input  wire                       s_axi_rready,

    // APB master signals
    output wire [ADDR_WIDTH-1:0]      paddr,
    output wire                       pwrite,
    output wire                       psel,
    output wire                       penable,
    output wire [DATA_WIDTH-1:0]      pwdata,
    output wire [(DATA_WIDTH/8)-1:0]  pstrb,
    input  wire [DATA_WIDTH-1:0]      prdata,
    input  wire                       pready,
    input  wire                       pslverr
);

    localparam [1:0] IDLE_S   = 2'd0,
                     SETUP_S  = 2'd1,
                     ACCESS_S = 2'd2,
                     RESP_S   = 2'd3;

    reg [1:0] current_state;
    reg [1:0] next_state;

    reg [ADDR_WIDTH-1:0]     reg_addr;
    reg [DATA_WIDTH-1:0]     reg_wdata;
    reg [(DATA_WIDTH/8)-1:0] reg_wstrb;
    reg [DATA_WIDTH-1:0]     reg_rdata;
    reg                      reg_write_op;
    reg                      reg_error;
    reg                      aw_pending;
    reg                      w_pending;

    wire aw_handshake;
    wire w_handshake;
    wire ar_handshake;
    wire write_request_complete;

    assign aw_handshake = s_axi_awvalid && s_axi_awready;
    assign w_handshake  = s_axi_wvalid && s_axi_wready;
    assign ar_handshake = s_axi_arvalid && s_axi_arready;

    assign write_request_complete =
        (aw_pending || aw_handshake) &&
        (w_pending  || w_handshake);

    // State register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            current_state <= IDLE_S;
        else
            current_state <= next_state;
    end

    // Next-state logic
    always @* begin
        next_state = current_state;
        case (current_state)
            IDLE_S: begin
                if (write_request_complete || ar_handshake)
                    next_state = SETUP_S;
            end
            SETUP_S: begin
                next_state = ACCESS_S;
            end
            ACCESS_S: begin
                if (pready)
                    next_state = RESP_S;
            end
            RESP_S: begin
                if (reg_write_op && s_axi_bready)
                    next_state = IDLE_S;
                else if (!reg_write_op && s_axi_rready)
                    next_state = IDLE_S;
            end
            default: begin
                next_state = IDLE_S;
            end
        endcase
    end

    // Transaction buffers and response storage
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            reg_addr     <= {ADDR_WIDTH{1'b0}};
            reg_wdata    <= {DATA_WIDTH{1'b0}};
            reg_wstrb    <= {(DATA_WIDTH/8){1'b0}};
            reg_rdata    <= {DATA_WIDTH{1'b0}};
            reg_write_op <= 1'b0;
            reg_error    <= 1'b0;
            aw_pending   <= 1'b0;
            w_pending    <= 1'b0;
        end else begin
            if (current_state == IDLE_S) begin
                // AXI AW and W are captured independently.
                if (aw_handshake)
                    reg_addr <= s_axi_awaddr;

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
                    if (aw_handshake)
                        aw_pending <= 1'b1;
                    if (w_handshake)
                        w_pending <= 1'b1;
                end

                if (ar_handshake) begin
                    reg_addr     <= s_axi_araddr;
                    reg_write_op <= 1'b0;
                    reg_error    <= 1'b0;
                end
            end

            if (current_state == ACCESS_S && pready) begin
                reg_error <= pslverr;
                if (!reg_write_op)
                    reg_rdata <= prdata;
            end
        end
    end

    // Accept one outstanding AXI transaction at a time.
    assign s_axi_awready = (current_state == IDLE_S) && !aw_pending;
    assign s_axi_wready  = (current_state == IDLE_S) && !w_pending;
    assign s_axi_arready =
        (current_state == IDLE_S) &&
        !aw_pending && !w_pending &&
        !s_axi_awvalid && !s_axi_wvalid;

    assign s_axi_bresp  = reg_error ? 2'b10 : 2'b00;
    assign s_axi_bvalid = (current_state == RESP_S) && reg_write_op;
    assign s_axi_rdata  = reg_rdata;
    assign s_axi_rresp  = reg_error ? 2'b10 : 2'b00;
    assign s_axi_rvalid = (current_state == RESP_S) && !reg_write_op;

    assign paddr   = reg_addr;
    assign pwdata  = reg_wdata;
    assign pstrb   = reg_write_op ? reg_wstrb : {(DATA_WIDTH/8){1'b0}};
    assign pwrite  = reg_write_op;
    assign psel    = (current_state == SETUP_S) || (current_state == ACCESS_S);
    assign penable = (current_state == ACCESS_S);
endmodule

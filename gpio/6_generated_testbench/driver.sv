module tb_driver (
  input logic clk_i,
  input logic rst_ni
);
  import tb_pkg::*;

  // Build a legal TL-UL request with valid integrity fields.
  function automatic tlul_pkg::tl_h2d_t tb_make_req(
    input logic        write,
    input logic [31:0] addr,
    input logic [31:0] data,
    input logic [3:0]  be
  );
    tlul_pkg::tl_h2d_t r;
    r = tlul_pkg::TL_H2D_DEFAULT;
    r.a_valid   = 1'b1;
    r.a_opcode  = write ? tlul_pkg::PutFullData : tlul_pkg::Get;
    r.a_param   = 3'h0;
    r.a_size    = 2'h2;
    r.a_source  = 8'h0;
    r.a_address = addr;
    r.a_mask    = be;
    r.a_data    = write ? data : '0;
    r.a_user    = tlul_pkg::TL_A_USER_DEFAULT;
    r.d_ready   = 1'b1;
    r.a_user.cmd_intg  = tlul_pkg::get_cmd_intg(r);
    r.a_user.data_intg = tlul_pkg::get_data_intg(r.a_data);
    return r;
  endfunction

  // Write a register through TL-UL.
  task automatic tb_write(
    ref   logic              clk,
    ref   tlul_pkg::tl_h2d_t tl_h,
    ref   tlul_pkg::tl_d2h_t tl_d,
    input logic [31:0]       addr,
    input logic [31:0]       data
  );
    int unsigned guard;
    tl_h = tb_make_req(1'b1, addr, data, 4'hf);
    guard = 0;
    do begin
      @(posedge clk);
      guard++;
    end while (!tl_d.a_ready && guard < 100);
    tl_h = tlul_pkg::TL_H2D_DEFAULT;
    tl_h.a_valid = 1'b0;
    guard = 0;
    while (!tl_d.d_valid && guard < 100) begin
      @(posedge clk);
      guard++;
    end
    @(posedge clk);
  endtask

  // Read a register through TL-UL.
  task automatic tb_read(
    ref   logic              clk,
    ref   tlul_pkg::tl_h2d_t tl_h,
    ref   tlul_pkg::tl_d2h_t tl_d,
    input logic [31:0]       addr,
    output logic [31:0]      data
  );
    int unsigned guard;
    tl_h = tb_make_req(1'b0, addr, 32'h0, 4'hf);
    guard = 0;
    do begin
      @(posedge clk);
      guard++;
    end while (!tl_d.a_ready && guard < 100);
    tl_h = tlul_pkg::TL_H2D_DEFAULT;
    tl_h.a_valid = 1'b0;
    guard = 0;
    while (!tl_d.d_valid && guard < 100) begin
      @(posedge clk);
      guard++;
    end
    data = tl_d.d_data;
    @(posedge clk);
  endtask

  // Drive GPIO input pins.
  task automatic tb_drive_pins(
    ref   logic [31:0] pins,
    input logic [31:0] value
  );
    pins = value;
  endtask

  // Pulse strap enable for one cycle.
  task automatic tb_pulse_strap(
    ref logic clk,
    ref logic strap
  );
    @(posedge clk);
    strap = 1'b1;
    @(posedge clk);
    strap = 1'b0;
    @(posedge clk);
  endtask

  logic unused_drv;
  assign unused_drv = clk_i ^ rst_ni;
endmodule

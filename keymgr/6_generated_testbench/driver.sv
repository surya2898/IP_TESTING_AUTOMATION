module driver (
  tb_if vif
);
  import tb_pkg::*;

  task automatic tl_write(input logic [31:0] addr, input logic [31:0] data);
    int unsigned cnt;
    @(posedge vif.clk_i);
    vif.tl_i.a_valid   <= 1'b1;
    vif.tl_i.a_opcode  <= tlul_pkg::PutFullData;
    vif.tl_i.a_param   <= 3'h0;
    vif.tl_i.a_size    <= 2'h2;
    vif.tl_i.a_source  <= 8'h0;
    vif.tl_i.a_address <= addr;
    vif.tl_i.a_mask    <= 4'hf;
    vif.tl_i.a_data    <= data;
    vif.tl_i.a_user    <= tl_a_user_for(tlul_pkg::PutFullData, addr, 4'hf, data);
    vif.tl_i.d_ready   <= 1'b1;
    cnt = 0;
    do begin
      @(posedge vif.clk_i);
      cnt++;
    end while (!vif.tl_o.a_ready && cnt < TIMEOUT_CYCLES);
    vif.tl_i.a_valid <= 1'b0;
    cnt = 0;
    while (!vif.tl_o.d_valid && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      cnt++;
    end
    @(posedge vif.clk_i);
  endtask

  task automatic tl_read(input logic [31:0] addr, output logic [31:0] data);
    int unsigned cnt;
    @(posedge vif.clk_i);
    vif.tl_i.a_valid   <= 1'b1;
    vif.tl_i.a_opcode  <= tlul_pkg::Get;
    vif.tl_i.a_param   <= 3'h0;
    vif.tl_i.a_size    <= 2'h2;
    vif.tl_i.a_source  <= 8'h0;
    vif.tl_i.a_address <= addr;
    vif.tl_i.a_mask    <= 4'hf;
    vif.tl_i.a_data    <= 32'h0;
    vif.tl_i.a_user    <= tl_a_user_for(tlul_pkg::Get, addr, 4'hf, 32'h0);
    vif.tl_i.d_ready   <= 1'b1;
    cnt = 0;
    do begin
      @(posedge vif.clk_i);
      cnt++;
    end while (!vif.tl_o.a_ready && cnt < TIMEOUT_CYCLES);
    vif.tl_i.a_valid <= 1'b0;
    data = 32'h0;
    cnt = 0;
    while (!vif.tl_o.d_valid && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      cnt++;
    end
    data = vif.tl_o.d_data;
    @(posedge vif.clk_i);
  endtask

  // Apply reset to all reset domains
  task automatic apply_reset();
    vif.init_inputs();
    vif.rst_ni          = 1'b0;
    vif.rst_shadowed_ni = 1'b0;
    vif.rst_edn_ni      = 1'b0;
    repeat (RESET_CYCLES) @(posedge vif.clk_i);
    vif.rst_ni          = 1'b1;
    vif.rst_shadowed_ni = 1'b1;
    vif.rst_edn_ni      = 1'b1;
    repeat (RESET_CYCLES) @(posedge vif.clk_i);
  endtask

  // Idle helper: hold external protocol inputs at safe values
  task automatic drive_idle();
    vif.tl_i.a_valid  = 1'b0;
    vif.tl_i.d_ready  = 1'b1;
    vif.kmac_data_i   = '0;
    vif.edn_i         = '0;
    vif.alert_rx_i    = '0;
  endtask

  // Respond to a KMAC request with a simple ready/valid response
  task automatic kmac_respond(input logic [383:0] dig0, input logic [383:0] dig1);
    vif.kmac_data_i.req_ready  = 1'b1;
    vif.kmac_data_i.rsp_valid  = 1'b1;
    vif.kmac_data_i.digest_s0  = dig0;
    vif.kmac_data_i.digest_s1  = dig1;
    vif.kmac_data_i.error      = 1'b0;
    vif.kmac_data_i.rsp_finish = 1'b1;
    @(posedge vif.clk_i);
    vif.kmac_data_i = '0;
  endtask

  // Acknowledge an EDN request
  task automatic edn_ack(input logic [31:0] bus);
    vif.edn_i.edn_ack  = 1'b1;
    vif.edn_i.edn_fips = 1'b1;
    vif.edn_i.edn_bus  = bus;
    @(posedge vif.clk_i);
    vif.edn_i = '0;
  endtask

  // Drive valid OTP/flash/ROM/LC inputs
  task automatic drive_valid_inputs();
    vif.lc_keymgr_en_i = lc_ctrl_pkg::On;
    vif.otp_key_i.creator_root_key_share0_valid = 1'b1;
    vif.otp_key_i.creator_root_key_share1_valid = 1'b1;
    vif.otp_key_i.creator_seed_valid = 1'b1;
    vif.otp_key_i.owner_seed_valid   = 1'b1;
    vif.rom_digest_i.valid = 1'b1;
    vif.rom_digest_i.data  = 256'h1;
  endtask

  // Start an operation: write CONTROL_SHADOWED twice (shadowed) then START
  task automatic start_op(input logic [2:0] op, input logic cdi,
                          input logic [1:0] dest);
    logic [31:0] v;
    v = make_control(op, cdi, dest);
    tl_write(CONTROL_SHADOWED_OFFSET, v);
    tl_write(CONTROL_SHADOWED_OFFSET, v);
    tl_write(START_OFFSET, 32'h1);
  endtask

  // Wait for op-done interrupt output
  task automatic wait_op_done(output bit done);
    int unsigned cnt;
    cnt = 0;
    while (!vif.intr_op_done_o && cnt < TIMEOUT_CYCLES) begin
      @(posedge vif.clk_i);
      cnt++;
    end
    done = vif.intr_op_done_o;
  endtask

endmodule

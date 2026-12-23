package tb_pkg;

  // Clock periods (time units of the testbench)
  localparam int CLK_PERIOD_NS     = 10;
  localparam int EDN_CLK_PERIOD_NS = 12;
  localparam int RESET_CYCLES      = 10;
  localparam int TIMEOUT_CYCLES    = 2000;

  // Register offsets, reset defaults, reset masks
  localparam logic [31:0] INTR_STATE_OFFSET = 32'h0;
  localparam logic [31:0] INTR_STATE_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] INTR_STATE_RESET_MASK = 32'h1;
  localparam logic [31:0] INTR_ENABLE_OFFSET = 32'h4;
  localparam logic [31:0] INTR_ENABLE_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] INTR_ENABLE_RESET_MASK = 32'h1;
  localparam logic [31:0] INTR_TEST_OFFSET = 32'h8;
  localparam logic [31:0] INTR_TEST_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] INTR_TEST_RESET_MASK = 32'h1;
  localparam logic [31:0] ALERT_TEST_OFFSET = 32'hc;
  localparam logic [31:0] ALERT_TEST_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ALERT_TEST_RESET_MASK = 32'h3;
  localparam logic [31:0] CFG_REGWEN_OFFSET = 32'h10;
  localparam logic [31:0] CFG_REGWEN_RESET_DEFAULT = 32'h1;
  localparam logic [31:0] CFG_REGWEN_RESET_MASK = 32'h1;
  localparam logic [31:0] START_OFFSET = 32'h14;
  localparam logic [31:0] START_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] START_RESET_MASK = 32'h1;
  localparam logic [31:0] CONTROL_SHADOWED_OFFSET = 32'h18;
  localparam logic [31:0] CONTROL_SHADOWED_RESET_DEFAULT = 32'h10;
  localparam logic [31:0] CONTROL_SHADOWED_RESET_MASK = 32'h30f0;
  localparam logic [31:0] SIDELOAD_CLEAR_OFFSET = 32'h1c;
  localparam logic [31:0] SIDELOAD_CLEAR_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SIDELOAD_CLEAR_RESET_MASK = 32'h7;
  localparam logic [31:0] RESEED_INTERVAL_REGWEN_OFFSET = 32'h20;
  localparam logic [31:0] RESEED_INTERVAL_REGWEN_RESET_DEFAULT = 32'h1;
  localparam logic [31:0] RESEED_INTERVAL_REGWEN_RESET_MASK = 32'h1;
  localparam logic [31:0] RESEED_INTERVAL_SHADOWED_OFFSET = 32'h24;
  localparam logic [31:0] RESEED_INTERVAL_SHADOWED_RESET_DEFAULT = 32'h100;
  localparam logic [31:0] RESEED_INTERVAL_SHADOWED_RESET_MASK = 32'hffff;
  localparam logic [31:0] SW_BINDING_REGWEN_OFFSET = 32'h28;
  localparam logic [31:0] SW_BINDING_REGWEN_RESET_DEFAULT = 32'h1;
  localparam logic [31:0] SW_BINDING_REGWEN_RESET_MASK = 32'h1;

  localparam logic [31:0] SEALING_SW_BINDING_0_OFFSET = 32'h2c;
  localparam logic [31:0] SEALING_SW_BINDING_0_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SEALING_SW_BINDING_0_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SEALING_SW_BINDING_1_OFFSET = 32'h30;
  localparam logic [31:0] SEALING_SW_BINDING_1_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SEALING_SW_BINDING_1_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SEALING_SW_BINDING_2_OFFSET = 32'h34;
  localparam logic [31:0] SEALING_SW_BINDING_2_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SEALING_SW_BINDING_2_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SEALING_SW_BINDING_3_OFFSET = 32'h38;
  localparam logic [31:0] SEALING_SW_BINDING_3_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SEALING_SW_BINDING_3_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SEALING_SW_BINDING_4_OFFSET = 32'h3c;
  localparam logic [31:0] SEALING_SW_BINDING_4_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SEALING_SW_BINDING_4_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SEALING_SW_BINDING_5_OFFSET = 32'h40;
  localparam logic [31:0] SEALING_SW_BINDING_5_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SEALING_SW_BINDING_5_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SEALING_SW_BINDING_6_OFFSET = 32'h44;
  localparam logic [31:0] SEALING_SW_BINDING_6_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SEALING_SW_BINDING_6_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SEALING_SW_BINDING_7_OFFSET = 32'h48;
  localparam logic [31:0] SEALING_SW_BINDING_7_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SEALING_SW_BINDING_7_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] ATTEST_SW_BINDING_0_OFFSET = 32'h4c;
  localparam logic [31:0] ATTEST_SW_BINDING_0_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ATTEST_SW_BINDING_0_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] ATTEST_SW_BINDING_1_OFFSET = 32'h50;
  localparam logic [31:0] ATTEST_SW_BINDING_1_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ATTEST_SW_BINDING_1_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] ATTEST_SW_BINDING_2_OFFSET = 32'h54;
  localparam logic [31:0] ATTEST_SW_BINDING_2_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ATTEST_SW_BINDING_2_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] ATTEST_SW_BINDING_3_OFFSET = 32'h58;
  localparam logic [31:0] ATTEST_SW_BINDING_3_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ATTEST_SW_BINDING_3_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] ATTEST_SW_BINDING_4_OFFSET = 32'h5c;
  localparam logic [31:0] ATTEST_SW_BINDING_4_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ATTEST_SW_BINDING_4_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] ATTEST_SW_BINDING_5_OFFSET = 32'h60;
  localparam logic [31:0] ATTEST_SW_BINDING_5_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ATTEST_SW_BINDING_5_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] ATTEST_SW_BINDING_6_OFFSET = 32'h64;
  localparam logic [31:0] ATTEST_SW_BINDING_6_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ATTEST_SW_BINDING_6_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] ATTEST_SW_BINDING_7_OFFSET = 32'h68;
  localparam logic [31:0] ATTEST_SW_BINDING_7_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ATTEST_SW_BINDING_7_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] SALT_0_OFFSET = 32'h6c;
  localparam logic [31:0] SALT_0_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SALT_0_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SALT_1_OFFSET = 32'h70;
  localparam logic [31:0] SALT_1_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SALT_1_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SALT_2_OFFSET = 32'h74;
  localparam logic [31:0] SALT_2_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SALT_2_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SALT_3_OFFSET = 32'h78;
  localparam logic [31:0] SALT_3_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SALT_3_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SALT_4_OFFSET = 32'h7c;
  localparam logic [31:0] SALT_4_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SALT_4_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SALT_5_OFFSET = 32'h80;
  localparam logic [31:0] SALT_5_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SALT_5_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SALT_6_OFFSET = 32'h84;
  localparam logic [31:0] SALT_6_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SALT_6_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SALT_7_OFFSET = 32'h88;
  localparam logic [31:0] SALT_7_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SALT_7_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] KEY_VERSION_OFFSET = 32'h8c;
  localparam logic [31:0] KEY_VERSION_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] KEY_VERSION_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] MAX_CREATOR_KEY_VER_REGWEN_OFFSET = 32'h90;
  localparam logic [31:0] MAX_CREATOR_KEY_VER_REGWEN_RESET_DEFAULT = 32'h1;
  localparam logic [31:0] MAX_CREATOR_KEY_VER_REGWEN_RESET_MASK = 32'h1;
  localparam logic [31:0] MAX_CREATOR_KEY_VER_SHADOWED_OFFSET = 32'h94;
  localparam logic [31:0] MAX_CREATOR_KEY_VER_SHADOWED_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] MAX_CREATOR_KEY_VER_SHADOWED_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] MAX_OWNER_INT_KEY_VER_REGWEN_OFFSET = 32'h98;
  localparam logic [31:0] MAX_OWNER_INT_KEY_VER_REGWEN_RESET_DEFAULT = 32'h1;
  localparam logic [31:0] MAX_OWNER_INT_KEY_VER_REGWEN_RESET_MASK = 32'h1;
  localparam logic [31:0] MAX_OWNER_INT_KEY_VER_SHADOWED_OFFSET = 32'h9c;
  localparam logic [31:0] MAX_OWNER_INT_KEY_VER_SHADOWED_RESET_DEFAULT = 32'h1;
  localparam logic [31:0] MAX_OWNER_INT_KEY_VER_SHADOWED_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] MAX_OWNER_KEY_VER_REGWEN_OFFSET = 32'ha0;
  localparam logic [31:0] MAX_OWNER_KEY_VER_REGWEN_RESET_DEFAULT = 32'h1;
  localparam logic [31:0] MAX_OWNER_KEY_VER_REGWEN_RESET_MASK = 32'h1;
  localparam logic [31:0] MAX_OWNER_KEY_VER_SHADOWED_OFFSET = 32'ha4;
  localparam logic [31:0] MAX_OWNER_KEY_VER_SHADOWED_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] MAX_OWNER_KEY_VER_SHADOWED_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] SW_SHARE0_OUTPUT_0_OFFSET = 32'ha8;
  localparam logic [31:0] SW_SHARE0_OUTPUT_0_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_0_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE0_OUTPUT_1_OFFSET = 32'hac;
  localparam logic [31:0] SW_SHARE0_OUTPUT_1_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_1_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE0_OUTPUT_2_OFFSET = 32'hb0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_2_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_2_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE0_OUTPUT_3_OFFSET = 32'hb4;
  localparam logic [31:0] SW_SHARE0_OUTPUT_3_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_3_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE0_OUTPUT_4_OFFSET = 32'hb8;
  localparam logic [31:0] SW_SHARE0_OUTPUT_4_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_4_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE0_OUTPUT_5_OFFSET = 32'hbc;
  localparam logic [31:0] SW_SHARE0_OUTPUT_5_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_5_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE0_OUTPUT_6_OFFSET = 32'hc0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_6_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_6_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE0_OUTPUT_7_OFFSET = 32'hc4;
  localparam logic [31:0] SW_SHARE0_OUTPUT_7_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE0_OUTPUT_7_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] SW_SHARE1_OUTPUT_0_OFFSET = 32'hc8;
  localparam logic [31:0] SW_SHARE1_OUTPUT_0_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_0_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE1_OUTPUT_1_OFFSET = 32'hcc;
  localparam logic [31:0] SW_SHARE1_OUTPUT_1_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_1_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE1_OUTPUT_2_OFFSET = 32'hd0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_2_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_2_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE1_OUTPUT_3_OFFSET = 32'hd4;
  localparam logic [31:0] SW_SHARE1_OUTPUT_3_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_3_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE1_OUTPUT_4_OFFSET = 32'hd8;
  localparam logic [31:0] SW_SHARE1_OUTPUT_4_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_4_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE1_OUTPUT_5_OFFSET = 32'hdc;
  localparam logic [31:0] SW_SHARE1_OUTPUT_5_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_5_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE1_OUTPUT_6_OFFSET = 32'he0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_6_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_6_RESET_MASK = 32'hffffffff;
  localparam logic [31:0] SW_SHARE1_OUTPUT_7_OFFSET = 32'he4;
  localparam logic [31:0] SW_SHARE1_OUTPUT_7_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] SW_SHARE1_OUTPUT_7_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] WORKING_STATE_OFFSET = 32'he8;
  localparam logic [31:0] WORKING_STATE_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] WORKING_STATE_RESET_MASK = 32'h7;
  localparam logic [31:0] OP_STATUS_OFFSET = 32'hec;
  localparam logic [31:0] OP_STATUS_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] OP_STATUS_RESET_MASK = 32'h3;
  localparam logic [31:0] ERR_CODE_OFFSET = 32'hf0;
  localparam logic [31:0] ERR_CODE_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] ERR_CODE_RESET_MASK = 32'h7;
  localparam logic [31:0] FAULT_STATUS_OFFSET = 32'hf4;
  localparam logic [31:0] FAULT_STATUS_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] FAULT_STATUS_RESET_MASK = 32'h3fff;
  localparam logic [31:0] DEBUG_OFFSET = 32'hf8;
  localparam logic [31:0] DEBUG_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] DEBUG_RESET_MASK = 32'h7f;

  // CONTROL_SHADOWED field encodings
  localparam logic [2:0] OP_ADVANCE            = 3'h0;
  localparam logic [2:0] OP_GENERATE_ID        = 3'h1;
  localparam logic [2:0] OP_GENERATE_SW_OUTPUT = 3'h2;
  localparam logic [2:0] OP_GENERATE_HW_OUTPUT = 3'h3;
  localparam logic [2:0] OP_DISABLE            = 3'h4;
  localparam logic       CDI_SEALING           = 1'b0;
  localparam logic       CDI_ATTESTATION       = 1'b1;
  localparam logic [1:0] DEST_NONE             = 2'h0;
  localparam logic [1:0] DEST_AES              = 2'h1;
  localparam logic [1:0] DEST_KMAC             = 2'h2;
  localparam logic [1:0] DEST_OTBN             = 2'h3;

  // Simple register transaction
  typedef struct {
    logic [31:0] addr;
    logic [31:0] data;
    logic        write;
  } reg_txn_t;

  // Build CONTROL_SHADOWED value from fields
  function automatic logic [31:0] make_control(logic [2:0] op, logic cdi,
                                               logic [1:0] dest);
    logic [31:0] v;
    v = 32'h0;
    v[6:4]   = op;
    v[7]     = cdi;
    v[13:12] = dest;
    return v;
  endfunction

  // Compare masked value against expected
  function automatic bit masked_match(logic [31:0] actual, logic [31:0] expected,
                                      logic [31:0] mask);
    return ((actual & mask) == (expected & mask));
  endfunction

  // Build a_user for a TL-UL request the DUT accepts, using tlul_pkg:
  // instr_type as in tlul_pkg::TL_A_USER_DEFAULT, and the command/data integrity that the
  // DUT's tlul_cmd_intg_chk recomputes. The integrity covers instr_type, address, opcode
  // and mask (cmd_intg) and a_data (data_intg), so these must be the values actually driven.
  function automatic tlul_pkg::tl_a_user_t tl_a_user_for(tlul_pkg::tl_a_op_e opcode,
                                                         logic [31:0] addr,
                                                         logic [3:0]  mask,
                                                         logic [31:0] data);
    tlul_pkg::tl_h2d_t req;
    req                     = '0;
    req.a_opcode            = opcode;
    req.a_address           = addr;
    req.a_mask              = mask;
    req.a_data              = data;
    req.a_user.instr_type   = prim_mubi_pkg::MuBi4False;
    req.a_user.cmd_intg     = tlul_pkg::get_cmd_intg(req);
    req.a_user.data_intg    = tlul_pkg::get_data_intg(data);
    return req.a_user;
  endfunction

endpackage

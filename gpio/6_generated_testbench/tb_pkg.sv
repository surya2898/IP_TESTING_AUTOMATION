package tb_pkg;

  localparam int TB_NUM_IOS = 32;
  localparam int TB_CLK_HALF_PS = 5000;

  localparam logic [31:0] GPIO_INTR_STATE_OFFSET = 32'h0;
  localparam logic [31:0] GPIO_INTR_STATE_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_INTR_STATE_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_INTR_ENABLE_OFFSET = 32'h4;
  localparam logic [31:0] GPIO_INTR_ENABLE_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_INTR_ENABLE_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_INTR_TEST_OFFSET = 32'h8;
  localparam logic [31:0] GPIO_INTR_TEST_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_INTR_TEST_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_ALERT_TEST_OFFSET = 32'hc;
  localparam logic [31:0] GPIO_ALERT_TEST_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_ALERT_TEST_RESET_MASK = 32'h1;

  localparam logic [31:0] GPIO_DATA_IN_OFFSET = 32'h10;
  localparam logic [31:0] GPIO_DATA_IN_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_DATA_IN_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_DIRECT_OUT_OFFSET = 32'h14;
  localparam logic [31:0] GPIO_DIRECT_OUT_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_DIRECT_OUT_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_MASKED_OUT_LOWER_OFFSET = 32'h18;
  localparam logic [31:0] GPIO_MASKED_OUT_LOWER_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_MASKED_OUT_LOWER_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_MASKED_OUT_UPPER_OFFSET = 32'h1c;
  localparam logic [31:0] GPIO_MASKED_OUT_UPPER_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_MASKED_OUT_UPPER_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_DIRECT_OE_OFFSET = 32'h20;
  localparam logic [31:0] GPIO_DIRECT_OE_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_DIRECT_OE_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_MASKED_OE_LOWER_OFFSET = 32'h24;
  localparam logic [31:0] GPIO_MASKED_OE_LOWER_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_MASKED_OE_LOWER_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_MASKED_OE_UPPER_OFFSET = 32'h28;
  localparam logic [31:0] GPIO_MASKED_OE_UPPER_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_MASKED_OE_UPPER_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_INTR_CTRL_EN_RISING_OFFSET = 32'h2c;
  localparam logic [31:0] GPIO_INTR_CTRL_EN_RISING_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_INTR_CTRL_EN_RISING_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_INTR_CTRL_EN_FALLING_OFFSET = 32'h30;
  localparam logic [31:0] GPIO_INTR_CTRL_EN_FALLING_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_INTR_CTRL_EN_FALLING_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_INTR_CTRL_EN_LVLHIGH_OFFSET = 32'h34;
  localparam logic [31:0] GPIO_INTR_CTRL_EN_LVLHIGH_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_INTR_CTRL_EN_LVLHIGH_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_INTR_CTRL_EN_LVLLOW_OFFSET = 32'h38;
  localparam logic [31:0] GPIO_INTR_CTRL_EN_LVLLOW_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_INTR_CTRL_EN_LVLLOW_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_CTRL_EN_INPUT_FILTER_OFFSET = 32'h3c;
  localparam logic [31:0] GPIO_CTRL_EN_INPUT_FILTER_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_CTRL_EN_INPUT_FILTER_RESET_MASK = 32'hffffffff;

  localparam logic [31:0] GPIO_HW_STRAPS_DATA_IN_VALID_OFFSET = 32'h40;
  localparam logic [31:0] GPIO_HW_STRAPS_DATA_IN_VALID_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_HW_STRAPS_DATA_IN_VALID_RESET_MASK = 32'h1;

  localparam logic [31:0] GPIO_HW_STRAPS_DATA_IN_OFFSET = 32'h44;
  localparam logic [31:0] GPIO_HW_STRAPS_DATA_IN_RESET_DEFAULT = 32'h0;
  localparam logic [31:0] GPIO_HW_STRAPS_DATA_IN_RESET_MASK = 32'hffffffff;

  typedef struct packed {
    logic        write;
    logic [31:0] addr;
    logic [31:0] data;
    logic [3:0]  be;
  } tb_reg_txn_t;

  function automatic logic [31:0] tb_mask_reset(input logic [31:0] value,
                                                input logic [31:0] mask);
    return value & mask;
  endfunction

endpackage

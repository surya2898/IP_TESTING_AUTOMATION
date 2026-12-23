package tb_pkg;

  // Register offsets
  localparam int unsigned UART_INTR_STATE_OFFSET   = 32'h0;
  localparam int unsigned UART_INTR_ENABLE_OFFSET  = 32'h4;
  localparam int unsigned UART_INTR_TEST_OFFSET    = 32'h8;
  localparam int unsigned UART_ALERT_TEST_OFFSET   = 32'hc;
  localparam int unsigned UART_CTRL_OFFSET         = 32'h10;
  localparam int unsigned UART_STATUS_OFFSET       = 32'h14;
  localparam int unsigned UART_RDATA_OFFSET        = 32'h18;
  localparam int unsigned UART_WDATA_OFFSET        = 32'h1c;
  localparam int unsigned UART_FIFO_CTRL_OFFSET    = 32'h20;
  localparam int unsigned UART_FIFO_STATUS_OFFSET  = 32'h24;
  localparam int unsigned UART_OVRD_OFFSET         = 32'h28;
  localparam int unsigned UART_VAL_OFFSET          = 32'h2c;
  localparam int unsigned UART_TIMEOUT_CTRL_OFFSET = 32'h30;

  // Reset defaults
  localparam logic [31:0] UART_INTR_STATE_RESET_DEFAULT   = 32'h101;
  localparam logic [31:0] UART_INTR_ENABLE_RESET_DEFAULT  = 32'h0;
  localparam logic [31:0] UART_INTR_TEST_RESET_DEFAULT    = 32'h0;
  localparam logic [31:0] UART_ALERT_TEST_RESET_DEFAULT   = 32'h0;
  localparam logic [31:0] UART_CTRL_RESET_DEFAULT         = 32'h0;
  localparam logic [31:0] UART_STATUS_RESET_DEFAULT       = 32'h3c;
  localparam logic [31:0] UART_RDATA_RESET_DEFAULT        = 32'h0;
  localparam logic [31:0] UART_WDATA_RESET_DEFAULT        = 32'h0;
  localparam logic [31:0] UART_FIFO_CTRL_RESET_DEFAULT    = 32'h0;
  localparam logic [31:0] UART_FIFO_STATUS_RESET_DEFAULT  = 32'h0;
  localparam logic [31:0] UART_OVRD_RESET_DEFAULT         = 32'h0;
  localparam logic [31:0] UART_VAL_RESET_DEFAULT          = 32'h0;
  localparam logic [31:0] UART_TIMEOUT_CTRL_RESET_DEFAULT = 32'h0;

  // Reset masks
  localparam logic [31:0] UART_INTR_STATE_RESET_MASK   = 32'h1ff;
  localparam logic [31:0] UART_INTR_ENABLE_RESET_MASK  = 32'h1ff;
  localparam logic [31:0] UART_INTR_TEST_RESET_MASK    = 32'h1ff;
  localparam logic [31:0] UART_ALERT_TEST_RESET_MASK   = 32'h1;
  localparam logic [31:0] UART_CTRL_RESET_MASK         = 32'hffff03f7;
  localparam logic [31:0] UART_STATUS_RESET_MASK       = 32'h3f;
  localparam logic [31:0] UART_RDATA_RESET_MASK        = 32'hff;
  localparam logic [31:0] UART_WDATA_RESET_MASK        = 32'hff;
  localparam logic [31:0] UART_FIFO_CTRL_RESET_MASK    = 32'hff;
  localparam logic [31:0] UART_FIFO_STATUS_RESET_MASK  = 32'hff00ff;
  localparam logic [31:0] UART_OVRD_RESET_MASK         = 32'h3;
  localparam logic [31:0] UART_VAL_RESET_MASK          = 32'hffff;
  localparam logic [31:0] UART_TIMEOUT_CTRL_RESET_MASK = 32'h80ffffff;

  // Interrupt bit positions
  localparam int unsigned INTR_TX_WATERMARK = 0;
  localparam int unsigned INTR_RX_WATERMARK = 1;
  localparam int unsigned INTR_TX_DONE      = 2;
  localparam int unsigned INTR_RX_OVERFLOW  = 3;
  localparam int unsigned INTR_RX_FRAME_ERR = 4;
  localparam int unsigned INTR_RX_BREAK_ERR = 5;
  localparam int unsigned INTR_RX_TIMEOUT   = 6;
  localparam int unsigned INTR_RX_PARITY_ERR = 7;
  localparam int unsigned INTR_TX_EMPTY     = 8;

  // CTRL bits
  localparam logic [31:0] CTRL_TX_EN = 32'h1;
  localparam logic [31:0] CTRL_RX_EN = 32'h2;

  typedef struct packed {
    logic        write;
    logic [31:0] addr;
    logic [31:0] data;
    logic [3:0]  mask;
  } reg_txn_t;

  function automatic logic [31:0] masked_reset(input logic [31:0] value,
                                               input logic [31:0] mask);
    return value & mask;
  endfunction

endpackage

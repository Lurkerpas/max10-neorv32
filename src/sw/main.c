#include <neorv32.h>
#include "blinker.h"

#define BAUD_RATE 19200
#define BLINK_PERIOD_MS 500
#define BLINK_PATTERN_SIZE 8
#define BLINK_PATTERN 0x65u
#define BLINK_MODE BLINKER_MODE_SHIFT_LEFT

int main(void) {
  neorv32_rte_setup();
  neorv32_uart_setup(NEORV32_UART0, BAUD_RATE,
                     UART_RX_IRQ_NONE, UART_TX_IRQ_NONE);

  blinker_init();
  blinker_configure(BLINK_PERIOD_MS,
                    BLINK_PATTERN_SIZE,
                    BLINK_MODE,
                    BLINK_PATTERN);

  while (1) {
    asm volatile ("wfi");
  }
}
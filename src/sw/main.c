#include <neorv32.h>

#define BAUD_RATE 19200

int main(void) {
  neorv32_rte_setup();
  neorv32_uart_setup(NEORV32_UART0, BAUD_RATE,
                     UART_RX_IRQ_NONE, UART_TX_IRQ_NONE);
  neorv32_uart0_puts("Hello Cruel World\n");

  return 0;
}
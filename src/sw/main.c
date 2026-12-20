#include <neorv32.h>
#include "blinker.h"

#define BAUD_RATE 19200
#define BLINK_PERIOD_MS 1000
#define BLINK_PATTERN_SIZE 8
#define BLINK_PATTERN 0x65u
#define BLINK_MODE BLINKER_MODE_SHIFT_LEFT
#define UART_REPORT_INTERVAL_MS 10000
#define BLINKER_BASE_ADDRESS ((uint32_t)0xF0000000u)

static void print_current_pattern(blinker_t *instance) {
  uint32_t pattern = blinker_get_output(instance);
  int bit_index;

  neorv32_uart0_printf("PATTERN: ");
  for (bit_index = BLINK_PATTERN_SIZE - 1; bit_index >= 0; bit_index--) {
    neorv32_uart0_putc(((pattern >> bit_index) & 1u) ? '1' : '0');
  }
  neorv32_uart0_putc('\n');
  neorv32_uart0_putc('\r'); /* carriage return required by Linux screen */
}

int main(void) {
  blinker_t blinker;

  neorv32_rte_setup();
  neorv32_uart_setup(NEORV32_UART0, BAUD_RATE,
                     UART_RX_IRQ_NONE, UART_TX_IRQ_NONE);

  neorv32_uart0_printf("Starting blinker...\n\r");

  blinker_init(&blinker, BLINKER_BASE_ADDRESS,
               neorv32_sysinfo_get_clk());
  blinker_configure(&blinker,
                    BLINK_PERIOD_MS,
                    BLINK_PATTERN_SIZE,
                    BLINK_MODE,
                    BLINK_PATTERN);

  while (1) {
    print_current_pattern(&blinker);
    neorv32_aux_delay_ms(neorv32_sysinfo_get_clk(),
                         UART_REPORT_INTERVAL_MS);
  }
}
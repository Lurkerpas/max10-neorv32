#include "blinker.h"

#include <neorv32.h>

#define BLINKER_ENABLE_BIT ((uint32_t)0)
#define BLINKER_INVERT_BIT ((uint32_t)1)
#define BLINKER_MODE_LOW_BIT ((uint32_t)2)
#define BLINKER_MODE_HIGH_BIT ((uint32_t)3)
#define BLINKER_PATTERN_SIZE_LOW_BIT ((uint32_t)11)
#define BLINKER_PATTERN_SIZE_HIGH_BIT ((uint32_t)15)
#define BLINKER_PERIOD_LOW_BIT ((uint32_t)16)
#define BLINKER_PERIOD_HIGH_BIT ((uint32_t)31)

#define CONTROL_REGISTER (BLINKER_BASE_ADDRESS + BLINKER_CONTROL_OFFSET)
#define PATTERN_REGISTER (BLINKER_BASE_ADDRESS + BLINKER_PATTERN_OFFSET)
#define OUTPUT_REGISTER (BLINKER_BASE_ADDRESS + BLINKER_OUTPUT_OFFSET)

static uint32_t blinker_read_control(void) {
  return neorv32_cpu_load_unsigned_word(CONTROL_REGISTER);
}

static void blinker_write_control(uint32_t control) {
  neorv32_cpu_store_unsigned_word(CONTROL_REGISTER, control);
}

void blinker_init(void) {
  blinker_write_control(0);
  blinker_set_pattern(0);
}

void blinker_set_enabled(uint8_t enabled) {
  uint32_t control = blinker_read_control();
  control &= ~((uint32_t)1 << BLINKER_ENABLE_BIT);
  control |= ((uint32_t)(enabled != 0)) << BLINKER_ENABLE_BIT;
  blinker_write_control(control);
}

void blinker_set_inverted(uint8_t inverted) {
  uint32_t control = blinker_read_control();
  control &= ~((uint32_t)1 << BLINKER_INVERT_BIT);
  control |= ((uint32_t)(inverted != 0)) << BLINKER_INVERT_BIT;
  blinker_write_control(control);
}

void blinker_set_mode(blinker_mode_t mode) {
  uint32_t control = blinker_read_control();
  uint32_t mode_value = (uint32_t)mode;
  uint32_t mode_mask = ((uint32_t)1 << (BLINKER_MODE_HIGH_BIT -
                                       BLINKER_MODE_LOW_BIT + 1)) - 1;

  control &= ~(mode_mask << BLINKER_MODE_LOW_BIT);
  control |= mode_value << BLINKER_MODE_LOW_BIT;
  blinker_write_control(control);
}

void blinker_set_pattern_size(uint32_t size) {
  uint32_t control = blinker_read_control();
  uint32_t size_mask = ((uint32_t)1 << (BLINKER_PATTERN_SIZE_HIGH_BIT -
                                        BLINKER_PATTERN_SIZE_LOW_BIT + 1)) - 1;

  control &= ~(size_mask << BLINKER_PATTERN_SIZE_LOW_BIT);
  control |= (size & size_mask) << BLINKER_PATTERN_SIZE_LOW_BIT;
  blinker_write_control(control);
}

void blinker_set_period_ms(uint32_t period_ms) {
  uint32_t control = blinker_read_control();
  uint32_t period_mask = ((uint32_t)1 << (BLINKER_PERIOD_HIGH_BIT -
                                          BLINKER_PERIOD_LOW_BIT + 1)) - 1;

  control &= ~(period_mask << BLINKER_PERIOD_LOW_BIT);
  control |= (period_ms & period_mask) << BLINKER_PERIOD_LOW_BIT;
  blinker_write_control(control);
}

void blinker_set_pattern(uint32_t pattern) {
  neorv32_cpu_store_unsigned_word(PATTERN_REGISTER, pattern);
}

void blinker_configure(uint32_t period_ms, uint32_t pattern_size,
                       blinker_mode_t mode, uint32_t pattern) {
  uint32_t control = 0;
  uint32_t size_mask = ((uint32_t)1 << (BLINKER_PATTERN_SIZE_HIGH_BIT -
                                        BLINKER_PATTERN_SIZE_LOW_BIT + 1)) - 1;
  uint32_t period_mask = ((uint32_t)1 << (BLINKER_PERIOD_HIGH_BIT -
                                          BLINKER_PERIOD_LOW_BIT + 1)) - 1;

  blinker_set_pattern(pattern);

  control |= ((uint32_t)1 << BLINKER_ENABLE_BIT);
  control |= ((uint32_t)mode << BLINKER_MODE_LOW_BIT);
  control |= (pattern_size & size_mask) << BLINKER_PATTERN_SIZE_LOW_BIT;
  control |= (period_ms & period_mask) << BLINKER_PERIOD_LOW_BIT;

  blinker_write_control(control);
}

uint32_t blinker_get_output(void) {
  return neorv32_cpu_load_unsigned_word(OUTPUT_REGISTER);
}

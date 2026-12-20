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
#define BLINKER_PERIOD_SCALE ((uint32_t)2048)
#define BLINKER_PERIOD_SCALE_SHIFT ((uint32_t)11)
#define MILLISECONDS_PER_SECOND ((uint32_t)1000)

static uint32_t blinker_control_register(blinker_t *instance) {
  return instance->base_address + BLINKER_CONTROL_OFFSET;
}

static uint32_t blinker_pattern_register(blinker_t *instance) {
  return instance->base_address + BLINKER_PATTERN_OFFSET;
}

static uint32_t blinker_output_register(blinker_t *instance) {
  return instance->base_address + BLINKER_OUTPUT_OFFSET;
}

static uint32_t blinker_read_control(blinker_t *instance) {
  return neorv32_cpu_load_unsigned_word(blinker_control_register(instance));
}

static void blinker_write_control(blinker_t *instance, uint32_t control) {
  neorv32_cpu_store_unsigned_word(blinker_control_register(instance), control);
}

void blinker_init(blinker_t *instance, uint32_t base_address,
                  uint32_t cpu_frequency_hz) {
  instance->base_address = base_address;
  instance->cpu_frequency_hz = cpu_frequency_hz;
  blinker_write_control(instance, 0);
  blinker_set_pattern(instance, 0);
}

void blinker_set_enabled(blinker_t *instance, uint8_t enabled) {
  uint32_t control = blinker_read_control(instance);
  control &= ~((uint32_t)1 << BLINKER_ENABLE_BIT);
  control |= ((uint32_t)(enabled != 0)) << BLINKER_ENABLE_BIT;
  blinker_write_control(instance, control);
}

void blinker_set_inverted(blinker_t *instance, uint8_t inverted) {
  uint32_t control = blinker_read_control(instance);
  control &= ~((uint32_t)1 << BLINKER_INVERT_BIT);
  control |= ((uint32_t)(inverted != 0)) << BLINKER_INVERT_BIT;
  blinker_write_control(instance, control);
}

void blinker_set_mode(blinker_t *instance, blinker_mode_t mode) {
  uint32_t control = blinker_read_control(instance);
  uint32_t mode_value = (uint32_t)mode;
  uint32_t mode_mask = ((uint32_t)1 << (BLINKER_MODE_HIGH_BIT -
                                       BLINKER_MODE_LOW_BIT + 1)) - 1;

  control &= ~(mode_mask << BLINKER_MODE_LOW_BIT);
  control |= mode_value << BLINKER_MODE_LOW_BIT;
  blinker_write_control(instance, control);
}

void blinker_set_pattern_size(blinker_t *instance, uint32_t size) {
  uint32_t control = blinker_read_control(instance);
  uint32_t size_mask = ((uint32_t)1 << (BLINKER_PATTERN_SIZE_HIGH_BIT -
                                        BLINKER_PATTERN_SIZE_LOW_BIT + 1)) - 1;

  control &= ~(size_mask << BLINKER_PATTERN_SIZE_LOW_BIT);
  control |= (size & size_mask) << BLINKER_PATTERN_SIZE_LOW_BIT;
  blinker_write_control(instance, control);
}

void blinker_set_period_ms(blinker_t *instance, uint32_t period_ms) {
  uint32_t clocks_per_ms = instance->cpu_frequency_hz /
                           MILLISECONDS_PER_SECOND;
  uint32_t period_clocks = period_ms * clocks_per_ms;
  blinker_set_period_clocks(instance, period_clocks);
}

void blinker_set_period_clocks(blinker_t *instance, uint32_t period_clocks) {
  uint32_t control = blinker_read_control(instance);
  uint32_t period_mask = ((uint32_t)1 << (BLINKER_PERIOD_HIGH_BIT -
                                          BLINKER_PERIOD_LOW_BIT + 1)) - 1;
  uint32_t period_units =
    (period_clocks + (BLINKER_PERIOD_SCALE / 2u)) >>
    BLINKER_PERIOD_SCALE_SHIFT;

  control &= ~(period_mask << BLINKER_PERIOD_LOW_BIT);
  control |= (period_units & period_mask) << BLINKER_PERIOD_LOW_BIT;
  blinker_write_control(instance, control);
}

void blinker_set_pattern(blinker_t *instance, uint32_t pattern) {
  neorv32_cpu_store_unsigned_word(blinker_pattern_register(instance), pattern);
}

void blinker_configure(blinker_t *instance, uint32_t period_ms,
                       uint32_t pattern_size, blinker_mode_t mode,
                       uint32_t pattern) {
  uint32_t control = 0;
  uint32_t size_mask = ((uint32_t)1 << (BLINKER_PATTERN_SIZE_HIGH_BIT -
                                        BLINKER_PATTERN_SIZE_LOW_BIT + 1)) - 1;
  uint32_t clocks_per_ms = instance->cpu_frequency_hz /
                           MILLISECONDS_PER_SECOND;
  uint32_t period_clocks = period_ms * clocks_per_ms;
  uint32_t period_units =
    (period_clocks + (BLINKER_PERIOD_SCALE / 2u)) >>
    BLINKER_PERIOD_SCALE_SHIFT;
  uint32_t period_mask = ((uint32_t)1 << (BLINKER_PERIOD_HIGH_BIT -
                                          BLINKER_PERIOD_LOW_BIT + 1)) - 1;

  blinker_set_pattern(instance, pattern);

  control |= ((uint32_t)1 << BLINKER_ENABLE_BIT);
  control |= ((uint32_t)mode << BLINKER_MODE_LOW_BIT);
  control |= (pattern_size & size_mask) << BLINKER_PATTERN_SIZE_LOW_BIT;
  control |= (period_units & period_mask) << BLINKER_PERIOD_LOW_BIT;

  blinker_write_control(instance, control);
}

uint32_t blinker_get_output(blinker_t *instance) {
  return neorv32_cpu_load_unsigned_word(blinker_output_register(instance));
}

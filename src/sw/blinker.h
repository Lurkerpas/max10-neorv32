#ifndef BLINKER_H
#define BLINKER_H

#include <stdint.h>

#define BLINKER_CONTROL_OFFSET ((uint32_t)0x00000000u)
#define BLINKER_PATTERN_OFFSET ((uint32_t)0x00000004u)
#define BLINKER_OUTPUT_OFFSET  ((uint32_t)0x00000008u)

typedef enum {
  BLINKER_MODE_ON_OFF = 0,
  BLINKER_MODE_SHIFT_LEFT = 1,
  BLINKER_MODE_SHIFT_RIGHT = 2
} blinker_mode_t;

typedef struct {
  uint32_t base_address;
  uint32_t cpu_frequency_hz;
} blinker_t;

void blinker_init(blinker_t *instance, uint32_t base_address,
                  uint32_t cpu_frequency_hz);
void blinker_set_enabled(blinker_t *instance, uint8_t enabled);
void blinker_set_inverted(blinker_t *instance, uint8_t inverted);
void blinker_set_mode(blinker_t *instance, blinker_mode_t mode);
void blinker_set_pattern_size(blinker_t *instance, uint32_t size);
void blinker_set_period_ms(blinker_t *instance, uint32_t period_ms);
void blinker_set_period_clocks(blinker_t *instance, uint32_t period_clocks);
void blinker_set_pattern(blinker_t *instance, uint32_t pattern);
void blinker_configure(blinker_t *instance, uint32_t period_ms,
                       uint32_t pattern_size, blinker_mode_t mode,
                       uint32_t pattern);
uint32_t blinker_get_output(blinker_t *instance);

#endif

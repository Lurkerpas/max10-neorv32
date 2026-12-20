#ifndef BLINKER_H
#define BLINKER_H

#include <stdint.h>

#define BLINKER_BASE_ADDRESS ((uint32_t)0xF0000000u)

#define BLINKER_CONTROL_OFFSET ((uint32_t)0x00000000u)
#define BLINKER_PATTERN_OFFSET ((uint32_t)0x00000004u)
#define BLINKER_OUTPUT_OFFSET  ((uint32_t)0x00000008u)

typedef enum {
  BLINKER_MODE_ON_OFF = 0,
  BLINKER_MODE_SHIFT_LEFT = 1,
  BLINKER_MODE_SHIFT_RIGHT = 2
} blinker_mode_t;

void blinker_init(void);
void blinker_set_enabled(uint8_t enabled);
void blinker_set_inverted(uint8_t inverted);
void blinker_set_mode(blinker_mode_t mode);
void blinker_set_pattern_size(uint32_t size);
void blinker_set_period_ms(uint32_t period_ms);
void blinker_set_pattern(uint32_t pattern);
void blinker_configure(uint32_t period_ms, uint32_t pattern_size,
                       blinker_mode_t mode, uint32_t pattern);
uint32_t blinker_get_output(void);

#endif

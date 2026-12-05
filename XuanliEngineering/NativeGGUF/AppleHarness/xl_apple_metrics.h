#pragma once
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
uint64_t xl20_available_memory(void);
uint64_t xl20_peak_rss_bytes(void);
uint64_t xl31_current_rss_bytes(void);
#ifdef __cplusplus
}
#endif

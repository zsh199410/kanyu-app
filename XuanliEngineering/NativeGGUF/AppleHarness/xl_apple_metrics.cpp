#include "xl_apple_metrics.h"
#include <os/proc.h>
#include <sys/resource.h>
uint64_t xl20_available_memory(void) { return (uint64_t)os_proc_available_memory(); }
uint64_t xl20_peak_rss_bytes(void) {
    struct rusage u{};
    return getrusage(RUSAGE_SELF, &u) == 0 && u.ru_maxrss > 0 ? (uint64_t)u.ru_maxrss : 0;
}

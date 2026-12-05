#include "xl_apple_metrics.h"
#include <os/proc.h>
#include <sys/resource.h>
uint64_t xl20_available_memory(void) { return (uint64_t)os_proc_available_memory(); }
uint64_t xl20_peak_rss_bytes(void) {
    struct rusage u{};
    return getrusage(RUSAGE_SELF, &u) == 0 && u.ru_maxrss > 0 ? (uint64_t)u.ru_maxrss : 0;
}

#include <mach/mach.h>
uint64_t xl31_current_rss_bytes(void) {
    mach_task_basic_info_data_t info{};
    mach_msg_type_number_t count = MACH_TASK_BASIC_INFO_COUNT;
    kern_return_t rc = task_info(mach_task_self(), MACH_TASK_BASIC_INFO, reinterpret_cast<task_info_t>(&info), &count);
    return rc == KERN_SUCCESS ? static_cast<uint64_t>(info.resident_size) : 0;
}

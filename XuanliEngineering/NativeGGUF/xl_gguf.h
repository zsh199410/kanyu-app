#pragma once
#include <stdint.h>
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct xl_gguf xl_gguf;
typedef void (*xl_text_callback)(const char *bytes, size_t count, void *user);
enum { XL_OK=0, XL_INVALID=1, XL_BUDGET=2, XL_LOAD=3, XL_DECODE=4, XL_CANCELLED=5, XL_OUTPUT=6, XL_EMPTY=7, XL_BUSY=8 };
xl_gguf *xl_create(void);
// The caller must independently validate file identity and derive a conservative available memory budget.
// All lifecycle calls are serialized; cancellation may be called concurrently.
int xl_load(xl_gguf *r, const char *path, uint64_t budget_bytes);
int xl_generate(xl_gguf *r, const char *prompt, int max_tokens, xl_text_callback callback, void *user, int *produced);
void xl_cancel(xl_gguf *r);
int xl_unload(xl_gguf *r);
// Destroy only when all callers have returned.
void xl_destroy(xl_gguf *r);
#ifdef __cplusplus
}
#endif

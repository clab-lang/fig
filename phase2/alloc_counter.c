/* Linux/glibc allocation request counter for separate diagnostic runs only. */
#include <stddef.h>
#include <stdint.h>
#include <stdatomic.h>
extern void *__libc_malloc(size_t);
extern void *__libc_calloc(size_t,size_t);
extern void *__libc_realloc(void *,size_t);
extern void __libc_free(void *);
static _Atomic uint64_t calls, bytes;
static void record(size_t n) {
 atomic_fetch_add_explicit(&calls,1,memory_order_relaxed);
 atomic_fetch_add_explicit(&bytes,n,memory_order_relaxed);
}
void *malloc(size_t n) { void *p=__libc_malloc(n); if(p) record(n); return p; }
void *calloc(size_t n,size_t s) { void *p=__libc_calloc(n,s); if(p) record(n*s); return p; }
void *realloc(void *p,size_t n) { void *q=__libc_realloc(p,n); if(q) record(n); return q; }
void free(void *p) { __libc_free(p); }
void fig_alloc_snapshot(uint64_t *c,uint64_t *b) {
 *c=atomic_load_explicit(&calls,memory_order_relaxed);
 *b=atomic_load_explicit(&bytes,memory_order_relaxed);
}

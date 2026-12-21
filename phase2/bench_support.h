#include <stdint.h>
#include <dlfcn.h>
#include <sys/resource.h>
static inline void fig_snapshot(uint64_t *c,uint64_t *b) {
 typedef void (*Fn)(uint64_t *,uint64_t *);
 Fn f=(Fn)dlsym(RTLD_DEFAULT,"fig_alloc_snapshot");
 *c=0; *b=0; if(f) f(c,b);
}
static inline long fig_peak_rss(void) {
 struct rusage r; if (getrusage(RUSAGE_SELF,&r)!=0) return -1;
#ifdef __APPLE__
 return r.ru_maxrss / 1024;
#else
 return r.ru_maxrss;
#endif
}

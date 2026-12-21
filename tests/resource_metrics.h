#ifdef _WIN32
#include <windows.h>
#include <psapi.h>
static unsigned long fig_test_handles(void) {
  DWORD n=0;
  return GetProcessHandleCount(GetCurrentProcess(), &n) ? n : 0;
}
static unsigned long long fig_test_working_set(void) {
  PROCESS_MEMORY_COUNTERS p;
  return GetProcessMemoryInfo(GetCurrentProcess(), &p, sizeof(p)) ? p.WorkingSetSize : 0;
}
#endif

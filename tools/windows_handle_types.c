/* Compare the types of Windows handles retained across raw SDL sessions. */
#ifdef _WIN32
#include <windows.h>
#include <winternl.h>
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef LONG (NTAPI *QuerySystem)(ULONG, void *, ULONG, ULONG *);
typedef LONG (NTAPI *QueryObject)(HANDLE, ULONG, void *, ULONG, ULONG *);
typedef struct {
  void *object;
  ULONG_PTR pid, handle;
  ULONG access;
  USHORT backtrace, type;
  ULONG attributes, reserved;
} HandleEntry;
typedef struct { ULONG_PTR count, reserved; HandleEntry entries[1]; } HandleList;
typedef struct { char name[128]; int count; } TypeCount;
static QuerySystem querySystem;
static QueryObject queryObject;

static int snapshot(TypeCount *types, int capacity) {
  ULONG size=1024*1024, used=0;
  HandleList *list=NULL;
  LONG status;
  do {
    free(list);
    list=malloc(size);
    if (!list) return -1;
    status=querySystem(64,list,size,&used);
    if (status < 0) size=used > size ? used+65536 : size*2;
  } while (status == (LONG)0xC0000004 && size < 128*1024*1024);
  if (status < 0) { free(list); return -1; }
  int n=0;
  for (ULONG_PTR i=0;i<list->count;i++) {
    HandleEntry *e=&list->entries[i];
    if (e->pid != GetCurrentProcessId()) continue;
    union { void *align; unsigned char data[2048]; } buf;
    if (queryObject((HANDLE)e->handle,2,buf.data,sizeof(buf.data),NULL) < 0) continue;
    UNICODE_STRING *s=(UNICODE_STRING *)buf.data;
    char name[128]={0};
    if (!s->Buffer || !WideCharToMultiByte(CP_UTF8,0,s->Buffer,s->Length/sizeof(WCHAR),name,sizeof(name)-1,NULL,NULL)) continue;
    int j=0;
    for (;j<n;j++) if (!strcmp(types[j].name,name)) break;
    if (j==n) {
      if (n==capacity) continue;
      strcpy(types[n].name,name); types[n].count=0; n++;
    }
    types[j].count++;
  }
  free(list);
  return n;
}
int main(int argc,char **argv) {
  HMODULE nt=GetModuleHandleW(L"ntdll.dll");
  querySystem=(QuerySystem)GetProcAddress(nt,"NtQuerySystemInformation");
  queryObject=(QueryObject)GetProcAddress(nt,"NtQueryObject");
  if (!querySystem || !queryObject) return 2;
  const char *mode=argc>1 ? argv[1] : "gamepad";
  Uint32 flags=0;
  if (!strcmp(mode,"gamepad")) flags=SDL_INIT_GAMEPAD;
  else if (!strcmp(mode,"joystick")) flags=SDL_INIT_JOYSTICK;
  else if (!strcmp(mode,"video")) flags=SDL_INIT_VIDEO;
  else if (!strcmp(mode,"events")) flags=SDL_INIT_EVENTS;
  else if (strcmp(mode,"none")) return 2;
  SDL_SetMainReady();
  if (!SDL_Init(flags)) { fprintf(stderr,"%s\n",SDL_GetError()); return 3; }
  SDL_Quit();
  TypeCount before[64]={{0}}, after[64]={{0}};
  int nb=snapshot(before,64);
  if (nb<0) return 4;
  for (int i=0;i<100;i++) {
    if (!SDL_Init(flags)) { fprintf(stderr,"%s\n",SDL_GetError()); return 3; }
    SDL_Quit();
  }
  int na=snapshot(after,64);
  if (na<0) return 4;
  printf("mode=%s cycles=100\n",mode);
  for (int i=0;i<na;i++) {
    int old=0;
    for (int j=0;j<nb;j++) if (!strcmp(after[i].name,before[j].name)) old=before[j].count;
    if (after[i].count != old)
      printf("type=%s before=%d after=%d delta=%+d\n",after[i].name,old,after[i].count,after[i].count-old);
  }
  return 0;
}
#else
int main(void) { return 2; }
#endif

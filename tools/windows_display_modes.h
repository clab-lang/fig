#ifdef _WIN32
#include <windows.h>
#include <string.h>
#include <stdio.h>
static DEVMODEW fig_original_mode;
static int fig_mode_saved;
static int fig_test_change_mode(void) {
  DEVMODEW mode;
  memset(&fig_original_mode,0,sizeof(fig_original_mode));
  fig_original_mode.dmSize=sizeof(fig_original_mode);
  if (!EnumDisplaySettingsW(NULL,ENUM_CURRENT_SETTINGS,&fig_original_mode)) return -100;
  fig_mode_saved=1;
  unsigned candidates=0, rejected=0, total=0;
  printf("current mode=%lux%lu depth=%lu\n", (unsigned long)fig_original_mode.dmPelsWidth,
    (unsigned long)fig_original_mode.dmPelsHeight,(unsigned long)fig_original_mode.dmBitsPerPel);
  for (DWORD i=0; ; ++i) {
    memset(&mode,0,sizeof(mode)); mode.dmSize=sizeof(mode);
    if (!EnumDisplaySettingsW(NULL,i,&mode)) break;
    ++total;
    if (mode.dmPelsWidth < 800 || mode.dmPelsHeight < 600 ||
        (mode.dmPelsWidth == fig_original_mode.dmPelsWidth &&
         mode.dmPelsHeight == fig_original_mode.dmPelsHeight) ||
        mode.dmBitsPerPel != fig_original_mode.dmBitsPerPel) continue;
    ++candidates;
    LONG test=ChangeDisplaySettingsW(&mode,CDS_TEST);
    if (test != DISP_CHANGE_SUCCESSFUL) { ++rejected; continue; }
    LONG status=ChangeDisplaySettingsW(&mode,0);
    if (status != DISP_CHANGE_SUCCESSFUL) { ++rejected; continue; }
    if (status == DISP_CHANGE_SUCCESSFUL)
      fflush(stdout);
      return (int)(mode.dmPelsWidth*10000 + mode.dmPelsHeight);
  }
  printf("enumerated=%u candidates=%u rejected=%u\n",total,candidates,rejected);
  fflush(stdout);
  return 0;
}
static int fig_test_restore_mode(void) {
  if (!fig_mode_saved) return 0;
  fig_mode_saved=0;
  return (int)ChangeDisplaySettingsW(&fig_original_mode,0);
}
#endif

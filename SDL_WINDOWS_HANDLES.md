# Windows SDL handle growth

## Finding

SDL 3.4.22 leaks one Windows Event handle per complete joystick or video initialization/shutdown cycle. Fig uses SDL gamepad initialization even in headless sessions, so repeated Fig sessions expose the leak. Ordinary process termination releases the handles.

The Windows SDL source creates `s_HotplugEvent` in `WIN_InitDeviceNotification`. In 3.4.22, `WIN_QuitDeviceNotification` stops and joins the hotplug thread but does not close that event. See [the tagged SDL source](https://github.com/libsdl-org/SDL/blob/release-3.4.22/src/core/windows/SDL_hid.c).

## Evidence

On the Windows 11 QEMU guest, a standalone C program using SDL directly enumerated the process's Windows handle types with the NT query APIs. Over 100 cycles, joystick and gamepad initialization each added 100 Event handles. Video initialization also added 100. Events-only and zero-flag initialization added none.

A clean build of the SDL 3.4.22 tag reproduced the growth. An isolated diagnostic build that closed `s_HotplugEvent` after joining the thread and reset it to `INVALID_HANDLE_VALUE` showed zero growth for both gamepad and video. This establishes an SDL cleanup defect. Fig does not own the handle and does not close SDL's internal resources.

The strict Fig test measured 232 to 282 handles with stock SDL and 227 to 227 with the corrected build, over 50 cycles after warmup. The stock test failed as expected.

The diagnostic SDL change was not bundled with Fig. Use an SDL build containing the upstream correction when available. Verify the actual installed build with the strict regression test before relying on it.

## Reproduce

On native Windows with SDL3 development files and a C compiler, build `tools/windows_handle_types.c` with SDL3 linked. For example, with MSYS2 UCRT64:

```powershell
gcc -DSDL_MAIN_HANDLED tools/windows_handle_types.c -lSDL3 -o handle-types.exe
.\handle-types.exe gamepad
.\handle-types.exe video
```

The probe reports changes in handle types. Its NT APIs are diagnostic only and are not used by Fig.

Run the strict Fig regression from the repository root.

```powershell
nim c -r --path:src tests/windows_handle_regression.nim
```

Or include it in the full suite with `FIG_TEST_SDL_HANDLES=1`. This opt-in check fails with the affected SDL 3.4.22 build and passes with the isolated corrected build. It is opt-in because the result depends on the native SDL build installed by the user.

Physical GPU performance, audible output on physical hardware and alternate physical display resolutions remain unverified.

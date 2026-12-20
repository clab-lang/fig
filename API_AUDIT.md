# API audit

The Simple loop now lets an imported UI start a frame at the first widget. A game without widgets creates no UI context. Explicit `uiFrame` remains available for themes and capture queries. Use one context per interactive region and avoid overlapping controls. Widget actions such as slider changes can be used as conditions or ignored. Core still takes explicit handles.

GPU submissions remain asynchronous. Nest `withGpuResource(name, expression)` inside `withGpu(device)` to release successfully created objects in reverse order. Wait on a fence before using downloaded data. A closed fence alone does not mean the device is done.

## Findings by priority

1. High risk. Extreme mask sizes and GPU binding counts could overflow before validation. Readback offsets could overflow during subtraction. Added bounds checks and invalid input tests.
2. Medium risk. A mouse release over a slider changed its value without a press. Reproduced a change from 0.25 to 0.85 and required a captured drag. Nil readback requests now report a GPU error.
3. Integration. SDL 3.4 has a dedicated GPU renderer path. Ordinary renderer textures remain tied to their own renderer.
4. Remaining work. User supplied shader metadata is trusted. Multiple windows share a global event queue. The input snapshot cannot retain independent histories for every window. Text editing and focus need more platform checks.

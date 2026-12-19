# Eden readiness

Eden is a proposed downstream artificial-life application. This assessment uses synthetic movement and perception workloads, not a neural-network implementation.

| Subsystem | Status | Evidence and constraints |
| --- | --- | --- |
| Headless lifecycle and timing | READY | Fixed-seed simulation matches rendered checksums, and the 15-minute run maintained its target rate. |
| Vectors and movement | READY | Geometry and movement regressions passed. |
| Spatial perception | READY WITH LIMITATIONS | Exact candidate queries matched brute force. Rebuild explicitly after movement. Clustering increases query cost. |
| Collision detection | READY WITH LIMITATIONS | Rectangles, circles and masks are available. Spatial candidates use outward-rounded bounds. |
| Large simulation | READY WITH LIMITATIONS | Short-run headless 60 TPS estimate is 32,500 agents with one query per agent per tick. Rendering reduces it to about 18,437. |
| Rendering | READY WITH LIMITATIONS | Batch rectangles and cached textures work. Workload-specific 60 FPS estimates vary greatly. |
| Input and audio | READY WITH LIMITATIONS | Desktop input and PulseAudio verified. Gamepad hardware remains unverified. |
| Evolving neural networks | UNVERIFIED | Fig provides primitives, not neural networks or training. Their compute and memory costs were not measured. |
| Windows and macOS | UNVERIFIED | No native tests on those systems. |

## Practical guidance

Use a fixed simulation timestep and separate rendering from simulation. Cache textures and text, batch simple shapes, and choose cell size using the actual population distribution. At 100,000 agents the measured headless workload reached about 9.18 TPS and 918,000 agent updates per second. At 10,000 agents it reached about 326 TPS and 3.26 million updates per second. These short-run numbers exclude neural inference, learning, reproduction and application logic.

The 60 Hz boundary estimates use a P95 tick budget of 16.667 ms over 30 ticks. They are not guaranteed long-run population limits. Budget headroom for neural work and rendering, then benchmark the real application. Before a large Eden release, consider incremental spatial updates, reusable query buffers and profiling of group rendering and text caching. These are recommendations, not prerequisites for starting a prototype.

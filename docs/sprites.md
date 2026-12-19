# Sprites

Sprites are optional references with position, size, velocity, color, layer and an optional texture. Add them to a Group, call update with elapsed seconds, and render to a window. Dead sprites are removed on update. The application owns textures and must close them before their window.

Use collides for exact floating-point rectangular extents and circleCollides for circles inscribed in the bounds. bounds returns an outward-rounded integer rectangle. Spatial queries use these conservative integer bounds, so a candidate may need a final collides check. Masks store one bit per pixel. maskFromSurface thresholds alpha. maskOverlap accepts the position of the second mask relative to the first.

For broad-phase queries, initialize a SpatialIndex, rebuild it after moving sprites, and query an area. Rebuild is explicit so applications control its cost.

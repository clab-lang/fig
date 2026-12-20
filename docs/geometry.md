# Drawing and geometry

Use draw.line, polyline, rectangle, roundedRectangle, circle, ellipse and polygon with either a Window or a Surface. Filled polygons use the even-odd scanline rule. Window drawing uses SDL renderer blending. Surface drawing writes the supplied RGBA values directly. Coordinates are in pixels, or logical coordinates when logical presentation is enabled.

Use rectangles for batches of filled window rectangles. Vec2 operations use float32 and angles in radians. Texture rotation uses degrees. Rectangles use half-open bounds. Circle overlap includes touching boundaries.

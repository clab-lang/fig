# Images

loadImage reads PNG, JPEG, BMP and other formats supported by stb_image. saveImage writes PNG, JPEG or BMP. JPEG discards alpha and uses the requested quality from 1 to 100.

crop requires a rectangle inside the source. scaled uses nearest-neighbor sampling unless smooth is true. flipped and rotated return new owned surfaces. Rotation is clockwise in degrees and uses nearest-neighbor sampling.

Use withPixels(surface, p) to read and write p[x,y] in a locked RGBA view. The view must remain inside the block. Do not close or otherwise modify the surface while locked. setColor and setAlpha configure blit modulation.

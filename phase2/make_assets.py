"""Generate the original checker PNG and sine-wave WAV used by Phase II examples."""
import math, pathlib, struct, wave, zlib
root = pathlib.Path(__file__).resolve().parents[1] / "examples/simple/assets"
root.mkdir(parents=True, exist_ok=True)
def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind+data)&0xffffffff)
pixels = b"".join(b"\0" + b"".join(bytes((40,190,130,255) if (x//8+y//8)%2 else (45,80,200,255))
                for x in range(32)) for y in range(32))
(root/"checker.png").write_bytes(b"\x89PNG\r\n\x1a\n" +
    chunk(b"IHDR",struct.pack(">IIBBBBB",32,32,8,6,0,0,0)) +
    chunk(b"IDAT",zlib.compress(pixels)) + chunk(b"IEND",b""))
with wave.open(str(root/"tone.wav"),"wb") as f:
    f.setparams((1,2,44100,0,"NONE","not compressed"))
    n=11025
    f.writeframes(b"".join(struct.pack("<h",int(5000*min(1,i/220,(n-1-i)/220)*
      math.sin(2*math.pi*440*i/44100))) for i in range(n)))

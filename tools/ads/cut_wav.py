#!/usr/bin/env python3
"""Takes the frames a render didn't keep out of its soundtrack.
    cut_wav.py <in.wav> <skips.txt> <fps> <out.wav>
skips.txt (written by tools/ads/ad_root.gd): the numbers of the frames that were drawn but not saved, counted
from the first frame drawn. Each is 1/fps of sound. No skips.txt: the wav is copied as it is."""
import os, shutil, sys, wave

src, skips, fps, out = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
if not os.path.exists(skips):
    shutil.copyfile(src, out)
    sys.exit(0)
gone = set(int(x) for x in open(skips).read().split())
w = wave.open(src, "rb")
per = w.getframerate() / fps
size = w.getsampwidth() * w.getnchannels()
data = w.readframes(w.getnframes())
keep = bytearray()
n = int(w.getnframes() / per)
for i in range(n):
    if i not in gone:
        keep += data[int(round(i * per)) * size:int(round((i + 1) * per)) * size]
o = wave.open(out, "wb")
o.setparams(w.getparams())
o.writeframes(bytes(keep))
o.close()

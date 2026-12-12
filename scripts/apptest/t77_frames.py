#!/usr/bin/env python3
"""T77 (Toby (moln)): an empty dark band in the lower part of the screen while the keyboard moves (D324). The app before
D324 (eaca91f8, run 49027189205) shows one of about 0.08 s per tap; main after D324 shows none (49025218825).

usage: t77_frames.py <gray.raw> <width> <height> <pts.txt> <out.md>
gray.raw: the recording's own frames (ffmpeg -fps_mode passthrough -pix_fmt gray -f rawvideo); pts.txt: one time per
frame (ffprobe pts_time). The recording has a variable frame rate (about 6 per second in Actions), so time is taken
from the frames, not from a fixed rate.

The Säg card's keyboard is dark even in light mode, so dark is not wrong by itself. A frame is wrong when a long band
of rows in the lower part is dark and even (no keys, no list): the empty ground D324 removed. Keys and the list
break the band; the row with Klar alone is about 0.15 of the part. Run 49019238822: keyboard up 0.14, the empty
ground 0.5 and more.
"""
import sys

raw, w, h, pts_file, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], sys.argv[5]
size = w * h
data = open(raw, "rb").read()
pts = [float(x) for x in open(pts_file).read().replace(",", " ").split()]
frames = min(len(data) // size, len(pts))
y0, y1 = int(h * 0.40), int(h * 0.97)
BAND = 0.30


def band(i: int) -> float:
    best = cur = 0
    base = i * size
    for y in range(y0, y1):
        row = data[base + y * w:base + (y + 1) * w]
        mean = sum(row) / w
        dev = (sum((b - mean) ** 2 for b in row[::3]) / len(row[::3])) ** 0.5
        if mean < 60 and dev < 8:
            cur += 1
            best = max(best, cur)
        else:
            cur = 0
    return best / (y1 - y0)


bands = [band(i) for i in range(frames)]
episodes = []  # (start, seconds, worst)
i = 0
while i < frames:
    if bands[i] > BAND:
        j = i
        while j + 1 < frames and bands[j + 1] > BAND:
            j += 1
        end = pts[j + 1] if j + 1 < frames else pts[j] + 0.1
        # A band that lasts to the last frames is the test ending (the app goes away), not a tap: run 49025218825
        # had one at 239.6 s of 242.2 s while all three taps were smooth.
        # (Run 49029187555: a band 0.8 s before the last frame, at about 5 frames per second.)
        if j < frames - 3 and end < pts[frames - 1] - 1.5:
            episodes.append((pts[i], end - pts[i], max(bands[i:j + 1])))
        i = j + 1
    else:
        i += 1
span = pts[frames - 1] - pts[0] if frames > 1 else 0
lines = [f"T77 keyboard on Start: {frames} frames over {span:.1f} s (about {frames / span if span else 0:.1f} per second)", ""]
for start, secs, worst in episodes:
    lines.append(f"empty dark band at {start:.2f} s for {secs:.2f} s (band {worst:.2f} of the lower part)")
if not episodes:
    lines.append("no empty dark band in any frame")
lines.append("")
# One episode can be the Simulator drawing its keys late under load; two or more is the app (the three taps are alike).
if len(episodes) >= 2:
    verdict = f"FEL an empty dark band while the keyboard moved, {len(episodes)} times"
elif episodes:
    verdict = "FYND one empty dark band (could be the Simulator drawing its keys late; check on a phone)"
else:
    verdict = "OK  no empty dark band while the keyboard moves"
lines.append(verdict)
open(out, "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
sys.exit(1 if len(episodes) >= 2 else 0)

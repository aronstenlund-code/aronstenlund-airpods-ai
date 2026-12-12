#!/usr/bin/env python3
"""T77 (Toby (moln)): how dark the lower half of the screen is, frame by frame, while the keyboard comes up.

usage: t77_frames.py <gray.raw> <width> <height> <fps> <video_start_epoch> <taps.txt> <out.md>
gray.raw: ffmpeg -pix_fmt gray -f rawvideo frames. A pixel under 60 (of 255) counts as dark. In light mode the list,
the card and the keys are light, so a large dark share in the lower half is the empty ground D324 removed.
"""
import sys

raw, w, h, fps, start, taps_file, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5]), sys.argv[6], sys.argv[7]
size = w * h
data = open(raw, "rb").read()
frames = len(data) // size
table = bytes(1 if b < 60 else 0 for b in range(256))
lower = range(int(h * 0.55) * w, int(h * 0.97) * w)  # the lower half, above the home indicator
lo, hi = lower.start, lower.stop
share = []
for i in range(frames):
    part = data[i * size + lo:i * size + hi].translate(table)
    share.append(part.count(1) / (hi - lo))
taps = [float(t) for t in open(taps_file).read().split()]
lines = [f"T77 keyboard on Start: {frames} frames at {fps:g} fps, video from {start:.3f}", ""]
worst_all = 0.0
for n, tap in enumerate(taps, 1):
    first = max(0, int((tap - start - 0.8) * fps))
    last = min(frames, int((tap - start + 2.0) * fps))
    window = share[first:last]
    if not window:
        lines.append(f"tap {n}: no frames in the video around it")
        continue
    worst = max(window)
    dark_frames = sum(1 for s in window if s > 0.5)
    worst_all = max(worst_all, worst)
    curve = " ".join(f"{s:.2f}" for s in window[::2])
    lines.append(f"tap {n}: {len(window)} frames, darkest {worst:.2f} of the lower half, frames over half dark: {dark_frames} ({dark_frames / fps:.2f} s)")
    lines.append(f"  every second frame: {curve}")
lines.append("")
verdict = "FEL the lower half went dark while the keyboard came up" if worst_all > 0.5 else "OK  no dark lower half while the keyboard came up"
lines.append(f"{verdict} (darkest {worst_all:.2f})")
open(out, "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
sys.exit(1 if worst_all > 0.5 else 0)

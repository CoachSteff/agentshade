#!/usr/bin/env python3
"""edit.py <take A> <take B> <take C> <out.mp4> [--draft] [--clean]: cuts the three takes into the demo, 1920x1080, 60 fps, no audio, nothing sped up.
--clean leaves out the titles, the end card, its blur and the zooms (the whole desktop all the time), for an edit that adds its own overlays,
and writes the cut points beside the film as <out>.cuts.json.
Cut points come from the takes' own logs (first frame, mouse clicks, agents finishing) and from the moment the picture turns dark,
so a new recording needs no new numbers."""
import os, re, subprocess, sys
W = os.environ["WORK"]; A, B, C, OUT = sys.argv[1:5]; DRAFT = "--draft" in sys.argv; CLEAN = "--clean" in sys.argv
FPS, X = 60, 0.5                                          # frames per second, crossfade seconds
PT_W, PT_H, BAR = 1440, 810, 25                           # the desktop in points; the menu bar is always cropped off

def log(take):
    t = open(f"{W}/takes/{take}.log").read()
    first = float(re.search(r"first-frame ([\d.]+)", t)[1]); t0 = float(re.search(r"^t0 ([\d.]+)", t, re.M)[1]) - first
    clicks = [float(m) - first for m in re.findall(r"^([\d.]+) click", t, re.M)]
    ends = [float(m) + t0 for m in re.findall(r"^([\d.]+) finish", t, re.M)]
    return clicks, ends

def shade(take):
    """Second at which the shade has begun to cover the desktop: the mean brightness falls below 85 % of the desktop's."""
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{W}/takes/{take}.mov", "-vf", "fps=20,scale=32:18,format=gray", "-t", "25", "-f", "rawvideo", "-"],
                         capture_output=True, check=True).stdout
    m = [sum(raw[i:i + 576]) / 576 for i in range(0, len(raw), 576)]
    return next(i for i in range(60, len(m)) if m[i] < m[40] * .85) / 20

ca, _ = log(A); _, ends = log(B); cc, _ = log(C); S = shade(B); CLOSE = ca[0]; SESSION, CORE, EMPTY = cc[1:4]
print(f"shade {S:.2f}  session {SESSION:.2f}  core {CORE:.2f}  panel closed {EMPTY:.2f}  finishes {[round(e, 1) for e in ends]}")

# A shot: take, start, length, camera keys (second in the shot, x, y, width in points), captions (name, from, to)
full = (PT_W / 2 - (PT_H - BAR) * 8 / 9, BAR, (PT_H - BAR) * 16 / 9)
near = (272, 25, 1102); panel = (400, 105, 1040)
s0, s1 = SESSION - 1.7, CORE - SESSION
shots = [
    (A, 1.0, CLOSE - .4, [(0, *near), (CLOSE - 2.3, *near), (CLOSE - 1.2, *full)], [("c1", .2, CLOSE - 2.2)]),
    (B, S - 1.0, 6.8, [(0, *full)], [("c2", .5, 6.2)]),
    (C, s0, s1 + 1.7 + 3.7, [(0, *full), (1.7, *full), (3.0, *panel), (s1 + .9, *panel), (s1 + 2.1, *full)], [("c3", .4, 3.6), ("c7", 3.7, s1 + .9), ("c4", s1 + 1.7, s1 + 5.0)]),
    (B, ends[1] - .9, ends[-1] - ends[1] + 5.2, [(0, *full)],
        [("c5", .6, ends[-1] - ends[1] + 1.4), ("c6", ends[-1] - ends[1] + 2.5, 99)]),
    (B, ends[-1] + 3.5, 4.6, [(0, *full)], []),
]

if CLEAN: shots = [(take, start, length, [(0, *full)], []) for take, start, length, keys, caps in shots]

def camera(keys, i, unit):
    """An ffmpeg expression for x, y or width that eases between the camera keys."""
    e = f"{keys[0][i] * unit:.3f}"
    for (t0, *a), (t1, *b) in zip(keys, keys[1:]):
        d = (b[i - 1] - a[i - 1]) * unit
        if abs(d) > .01: u = f"clip((it-{t0:.3f})/{t1 - t0:.3f},0,1)"; e += f"+{d:.3f}*({u}*{u}*(3-2*{u}))"
    return e

# zoompan moves in whole pixels; an enlarged source (four pixels to a point, two in a draft) keeps slow moves smooth.
WIDTH = {t: int(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=width", "-of", "csv=p=0", f"{W}/takes/{t}.mov"], capture_output=True, text=True, check=True).stdout) for t in (A, B, C)}
inputs, graph, last, at, film = [], [], None, 0.0, []
def add(*a): inputs.append(a); return len(inputs) - 1
for n, (take, start, length, keys, caps) in enumerate(shots):
    i = add("-ss", f"{start:.3f}", "-t", f"{length + 1:.3f}", "-i", f"{W}/takes/{take}.mov")
    px = WIDTH[take] // PT_W; UP = (2 if DRAFT else 4) // px; w = camera(keys, 3, 1); unit = px * UP
    up = f"scale=iw*{UP}:-1:flags=lanczos," if UP > 1 else ""
    graph.append(f"[{i}]settb=1/{FPS},fps={FPS}:start_time=0,{up}zoompan=z='{PT_W}/({w})':x='{camera(keys, 1, unit)}':y='{camera(keys, 2, unit)}':d=1:s=1920x1080:fps={FPS},"
                 f"trim=0:{length:.3f},setpts=PTS-STARTPTS,setsar=1,format=yuv444p{',gblur=sigma=14' if n == len(shots) - 1 and not CLEAN else ''}[s{n}]")
    v = f"s{n}"
    if n == len(shots) - 1 and not CLEAN: caps = [("end", .35, 99)]
    for name, t0, t1 in caps:
        t1 = min(t1, length + 1); c = add("-loop", "1", "-framerate", str(FPS), "-t", f"{length + 1:.3f}", "-i", f"{W}/titles/{name}.png")
        graph.append(f"[{c}]format=rgba,fade=in:st={t0:.3f}:d=0.35:alpha=1,fade=out:st={t1 - .35:.3f}:d=0.35:alpha=1[t{c}];[{v}][t{c}]overlay=eof_action=pass,trim=0:{length:.3f}[v{c}]"); v = f"v{c}"
    if last is None: last, at = v, length
    else: graph.append(f"[{last}]settb=1/{FPS},fps={FPS}[x{n}a];[{v}]settb=1/{FPS},fps={FPS}[x{n}b];[x{n}a][x{n}b]xfade=duration={X}:offset={at - X:.3f}[x{n}]"); last, at = f"x{n}", at + length - X
    film.append(at - length)
    print(f"shot {n + 1}: film {at - length:.2f} to {at:.2f}  (take {take} from {start:.2f})")
# The 10 s loop: five pieces of the film, each with its caption fully in view. loop.sh reads them.
done = film[3] + ends[-1] - ends[1] + 2.9
open(f"{W}/loop.txt", "w").writelines(f"{a:.3f} {b:.3f}\n" for a, b in [(.6, 2.8), (film[1] + .9, film[1] + 3.6), (film[2] + 4.2, film[2] + 6.7), (done, done + 1.3), (film[4] + 1, film[4] + 2.3)])
graph.append(f"[{last}]scale=out_range=tv,format=yuv420p[out]")
# The poster: the settled shade without a caption, straight from the take.
x, y, w = full
subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{S + 6:.2f}", "-i", f"{W}/takes/{B}.mov", "-frames:v", "1", "-q:v", "3", "-pix_fmt", "yuvj420p",
                "-vf", f"crop={w * 2:.0f}:{(PT_H - BAR) * 2}:{x * 2:.0f}:{y * 2},scale=1920:1080:flags=lanczos", f"{W}/poster.jpg"], check=True)
cmd = ["ffmpeg", "-v", "error", "-y", *[a for i in inputs for a in i], "-filter_complex", ";".join(graph), "-map", "[out]", "-an", "-t", f"{at:.3f}", "-r", str(FPS),
       "-c:v", "libx264", "-preset", "veryfast" if DRAFT else "slow", "-crf", os.environ.get("CRF", "19"), "-aq-mode", "3", "-profile:v", "high", "-level", "4.2",
       "-color_range", "tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-movflags", "+faststart", OUT]
if subprocess.run(cmd).returncode: sys.exit("ffmpeg failed")
if CLEAN:
    import json
    cuts = [{"shot": n + 1, "film": round(f, 3), "filmEnd": round(f + s[2], 3), "take": s[0], "takeSecond": round(s[1], 3), "length": round(s[2], 3)} for n, (f, s) in enumerate(zip(film, shots))]
    events = {"shadeBegins": (1, S), "sessionClick": (2, SESSION), "coreClick": (2, CORE)}
    ev = {k: round(film[n] + t - shots[n][1], 3) for k, (n, t) in events.items()}
    ev["finishes"] = [round(film[3] + e - shots[3][1], 3) for e in ends[1:]]
    json.dump({"film": OUT.rsplit("/", 1)[-1], "seconds": round(at, 3), "crossfade": X, "fps": FPS,
               "note": "film and filmEnd are seconds in the film; takeSecond is where the shot starts in its take (seconds after the take's first frame); shots overlap by the crossfade",
               "shots": cuts, "events": ev}, open(OUT.rsplit(".", 1)[0] + ".cuts.json", "w"), indent=1)
print(f"{OUT}: {at:.2f} s, {os.path.getsize(OUT) / 1e6:.1f} MB")

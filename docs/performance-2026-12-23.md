# Performance check, 23 December 2026 (B-062)

Does version 1.9.2 use more and more CPU and memory while the shade is up? CPU: yes. After about seven minutes the main thread is full and the picture drops from 30 to 2.4 frames a second. Memory: no steady growth within an hour. Both causes of the CPU use are fixed on branch `b062`; the same run then stays at 44% of one core and 30 frames a second.

Apple M2 Max, macOS 27.0.1, displays 3440x1440 and 1920x1080 (both not Retina), frame rate setting 30. The Mac was shared with other work, so the 1-minute load average stands beside every number. Steff's own copy (1.8.0) also had its shade up, behind the test copy's.

## 1.9.2, 61 minutes with the shade up in one go

21:22:11 to 22:23:44, nobody at the Mac. Load average 8.3 at the start, 5.0 at the end. CPU is process CPU time over the last minute, as a share of one core; RSS from `ps`, footprint from `footprint`.

| Minute | CPU | RSS (MB) | Footprint (MB) | Load |
|---|---|---|---|---|
| 1 | 101% | 618 | 414 | 6.3 |
| 5 | 71% | 646 | 434 | 6.9 |
| 10 | 110% | 646 | 437 | 25.9 |
| 15 | 109% | 646 | 294 | 10.4 |
| 20 | 109% | 646 | 206 | 5.3 |
| 25 | 109% | 646 | 172 | 7.2 |
| 30 | 108% | 646 | 123 | 4.3 |
| 35 | 108% | 646 | 133 | 5.0 |
| 40 | 109% | 646 | 113 | 8.8 |
| 45 | 109% | 646 | 133 | 5.7 |
| 50 | 108% | 646 | 132 | 6.0 |
| 55 | 108% | 646 | 113 | 6.1 |
| 60 | 109% | 646 | 132 | 6.1 |

The app and its tests were compiled and pictures were rendered on the same Mac during minutes 3 to 9. The step from 71% to 110% is not caused by that: the frame count run below, with no builds running, makes the same step a minute later.

Three-second `sample` of the copy. The first column is how many samples the main thread has; the next two are how many of those are in macOS's glyph bitmap lookup, and in comparing one stored glyph with another (top of stack).

| Minute | Main thread | In `CGGlyphBuilderLockBitmaps` | At `strike_key_equal` | On the scan queue |
|---|---|---|---|---|
| 1 | 1567 | 455 (29%) | 321 | 622 |
| 15 | 1726 | 1599 (93%) | 1387 | 576 |
| 30 | 1452 | 1397 (96%) | 1289 | none |
| 45 | 1414 | 1380 (98%) | 1262 | none |
| 60 | 1241 | 1100 (89%) | 997 | 595 |

No scan fell inside the samples at 30 and 45 minutes. Scans are started from the main thread, so a full main thread probably delays them; this was not measured.

## Verdict

**Glyph cache: confirmed, as CPU and lost frames.** The line around the dial ("AGENTSHADE · 3 AGENTS WORKING · …") turns a little with every frame. It was drawn letter by letter as text, and macOS keeps a bitmap for every letter at every angle. Each frame added more than a hundred, and looking one up means comparing it with the others one by one. CPU stops at about 107% because one thread cannot do more; from there the frame rate falls instead.

**Memory growth: not confirmed.** RSS rose from 618 to 646 MB in seven minutes and then stayed exactly there; the footprint fell. The 2.9 GB seen in 1.8.0 after more than ten hours did not come back within this hour, so its cause is not proven. The fixed build uses 96 MB.

**Scan loop: confirmed, for someone with many sessions.** The made-up home folder holds 10,000 old Craft Agents sessions and 4,500 old Claude Code transcripts, about as many as Steff has. Looking through them took 170 ms of CPU time per scan, every two seconds: about 8% of one core. With a few transcripts it costs next to nothing.

## The fix

- `Sources/TurningText.swift`: the turning line is made of letter outlines once per text, and only the finished shape turns. The outlines are thickened by 2.9% of the font size, because the text system does about the same; without that the line looked dimmer. A colour font without outlines still draws letter by letter, as before, so it keeps the old cost.
- `Sources/FolderWalk.swift`: asks macOS for each file's date directly instead of making a `URL` with its attributes for every old file. The same files are found: 52 ms per scan instead of 170, about 2.6% of one core.

Pictures from `--render` before and after, in seven combinations of theme, text style and size: only the line around the dial differs, by less than a quarter of a pixel in place, and its total brightness is within 4%.

## Fixed build, 22 minutes with the shade up

22:29:26 to 22:51:40, same home folder. Load average 5.8 at the start, 5.4 at the end.

| Minute | CPU | RSS (MB) | Footprint (MB) | Load |
|---|---|---|---|---|
| 1 | 45% | 96 | 114 | 4.4 |
| 5 | 45% | 96 | 118 | 2.8 |
| 10 | 44% | 96 | 130 | 5.7 |
| 15 | 44% | 96 | 102 | 5.3 |
| 20 | 45% | 96 | 110 | 4.6 |

| Sample at minute | Main thread | In `CGGlyphBuilderLockBitmaps` | At `strike_key_equal` | On the scan queue |
|---|---|---|---|---|
| 1 | 1240 | 5 (0.4%) | 0 | 118 |
| 15 | 1228 | 4 (0.3%) | 0 | 223 |

| | 1.9.2 | Fixed |
|---|---|---|
| CPU, minutes 10 to the end | 108% | 44% |
| RSS at the end | 646 MB | 96 MB |
| Glyph lookup on the main thread, minute 15 | 93% | 0.3% |

## Frame rate

Separate builds of both versions with one counter added to `SceneRenderer.draw`, 16 minutes each, load average 3.0 to 6.8. Both displays gave the same rate.

| Minute | 1.9.2 frames/s | 1.9.2 CPU | Fixed frames/s | Fixed CPU |
|---|---|---|---|---|
| 1 | 26.7 | 98% | 30.0 | 43% |
| 3 | 30.0 | 63% | 30.0 | 43% |
| 5 | 29.9 | 64% | 30.0 | 42% |
| 7 | 29.2 | 88% | 30.0 | 43% |
| 8 | 21.8 | 109% | 30.0 | 42% |
| 9 | 11.8 | 109% | 30.0 | 42% |
| 10 | 8.4 | 109% | 30.0 | 43% |
| 12 | 4.8 | 110% | 30.0 | 42% |
| 14 | 3.8 | 109% | 30.0 | 42% |

So any CPU figure for 1.9.2 depends on how long the shade has been up, and a two-minute measurement (86% in B-035) catches it on the way up.

## How to repeat it

```bash
./build.sh
mkdir -p /private/tmp/b062-app && cp -R build/Agentshade.app /private/tmp/b062-app/
plutil -replace CFBundleIdentifier -string io.github.coachsteff.agentshade.b062test /private/tmp/b062-app/Agentshade.app/Contents/Info.plist
codesign -f -s - /private/tmp/b062-app/Agentshade.app

# Only after 150 s without input, holding /tmp/agentshade-app.lock. Quit the copy (by pid) at the first input.
open -g -n --env CFFIXED_USER_HOME=/private/tmp/b062-home /private/tmp/b062-app/Agentshade.app --args -showOverlay YES
caffeinate -d -w $PID &

# Every 60 s
ps -o cputime=,rss= -p $PID; footprint -p $PID; sysctl -n vm.loadavg
ioreg -c IOHIDSystem | awk '/HIDIdleTime/{printf "%d",$NF/1e9; exit}'   # seconds without input
# At minute 1 and every 15 minutes
sample $PID 3 -file sample.txt
```

The home folder needs three transcripts in `.claude/projects/` whose last message calls a tool, touched every 20 seconds so that they count as working, plus the old sessions above. The pictures: `--render out.png --vault /private/tmp/Notebook --time 819564600` with `--size`, `--theme`, `--text` (or `--font`) and `--phase`, from the build before and the build after.

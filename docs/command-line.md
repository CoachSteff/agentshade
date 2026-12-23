# Command line

The app binary doubles as a test tool. The examples below call it `Agentshade`; its full path after a [build](building.md) is `build/Agentshade.app/Contents/MacOS/Agentshade`.

- [Ask what it sees](#ask-what-it-sees)
- [Draw the overlay: `--render`](#draw-the-overlay---render)
- [Draw Explore: `--explore`](#draw-explore---explore)
- [Picture the Settings window: `-snapshotSettings`](#picture-the-settings-window--snapshotsettings)
- [Start in a chosen state](#start-in-a-chosen-state)
- [Draw the app icon](#draw-the-app-icon)
- [Recipes](#recipes)

## Ask what it sees

| Option | Effect |
|---|---|
| `--scan` | Prints the sessions it sees right now |
| `--quiet` | Says whether anything would keep the overlay away right now |
| `--hotkey` | Prints which physical key types A on this keyboard, the key the default shortcut uses |

## Draw the overlay: `--render`

Draws one frame with sample agents and saves it as a PNG:

```bash
Agentshade --render out.png --size 2560x1600 --theme lore --text runes --vault /path/to/notes
```

Whatever you leave out comes from your saved settings, and that includes your own notes folder. Always pass a made-up `--vault` for a picture you will publish.

| Option | Effect |
|---|---|
| `--live` | Real agents instead of the sample ones |
| `--size WxH` | Picture size, 1 to 16384 per side; 2560x1600 when left out |
| `--theme NAME` | `space`, `lore`, `forest`, `grid`, `ocean`, `aurora` or `christmas` |
| `--text STYLE` | `readable`, `braille`, `runes` or `ogham` |
| `--font "Family"` | An installed font instead |
| `--vault /path` | The notes folder for the night sky |
| `--agents "A,B"` | Only these sample agents, by title, separated by commas |
| `--done "A"` | Shows these sample agents as finished |
| `--time SECONDS` | The scene clock, in seconds since 1 January 2001: the clock, the timer and everything that breathes or pulses |
| `--phase DEGREES` | The map's rotation. 40 is the usual still; it grows by 1 a second at the default speed |
| `--layer NAME` | Only part of the scene, see below |

An unknown title in `--agents` or `--done`, or either of them together with `--live`, exits 2. So does a bad number or layer.

Because of how `--time` and `--phase` count, `--time T+s --phase 40+s` is the overlay `s` seconds after `--time T --phase 40`.

The layers:

- `base`: background colour, constellation lines and names, headline, hint, date and legend.
- `twinkle0` to `twinkle3`: the notes' stars of one twinkle phase, at full brightness, on black.
- `icons`: the harness symbols, white, 64 pt each, in a strip.

## Draw Explore: `--explore`

Draws the overlay with something selected and its panel open, at 1800x1125:

```bash
Agentshade --explore out.png --select harness:codex --vault /path/to/notes
```

| Option | Effect |
|---|---|
| `--select TARGET` | Required. `session:…`, `harness:…`, `model:claude`, `core` or `group:0`; `none` draws the overlay with nothing selected and no panel |
| `--focus TARGET` | Also draws the keyboard focus ring on that target (same ids as `--select`, without `none`). An unknown id or no value exits 2 |
| `--return-corner CORNER` | Puts the *Return to work* button in `top-left`, `top-right`, `bottom-left` or `bottom-right`. Top right when left out, whatever your settings say. Another value or none exits 2 |
| `--theme`, `--vault` | As with `--render`, but your saved settings are not used: left out, they are `space` and `~/Developer/LeftBrain` when that folder exists |

**Exit codes** for `--render` and `--explore`: 0 on success, 2 with a one-line message on bad arguments, 1 when the file cannot be written.

## Picture the Settings window: `-snapshotSettings`

Saves a picture of the Settings window, sidebar included, using demo agents, and quits:

```bash
Agentshade -snapshotSettings out.png -settingsPane look
```

The window server takes the picture, as on screen. Your own window needs no screen recording permission.

These options go with it:

| Option | Effect |
|---|---|
| `-settingsPane look` | The pane to select: `overlay`, `quiet`, `notify`, `look`, `agents`, `general` or `about` |
| `-snapshotAppearance dark` | Draws in dark (or `light`) for this run only; the system appearance and saved settings are left alone |
| `-snapshotScale 2` | A Retina picture at twice the pixel size, also from a non-Retina screen |
| `-settingsScrollTo shortcut` | Scrolls the Overlay pane to its Shortcut card. Any card title in lower case works too (`feel`, `night sky`), and `end` scrolls to the bottom of the pane. Also works with `-openSettings YES` |
| `-settingsSheet harness` | With `-settingsPane agents` (or `-openSettings YES`), opens the sheet that adds a harness, or edits the first of your own; the picture then shows the sheet |
| `-simulatedLatestVersion 9.9.9` | Answers the update check with this release instead of asking GitHub: no network, nothing stored. It is the only way an update notice appears in the picture. Also works without `-snapshotSettings` |
| `-simulatedShortcutClash YES` | Shows the warning for ⌃⌥⌘K held exclusively by another app, as if you had just pressed it; nothing is registered |
| `-simulatedHarness /tmp/otter` | Lists a made-up harness of your own, Otter, on that folder instead of your real ones; nothing is saved |

## Start in a chosen state

| Option | Effect |
|---|---|
| `-showOverlay YES` | Starts with the overlay up |
| `-openSettings YES` | Starts with Settings open |

## Draw the app icon

`--icon out.png` draws the app icon at 1024 px.

## Recipes

### Check all fourteen Settings pictures

Settings opens on your screen for a few seconds per picture, and your saved settings stay as they were:

```bash
mkdir -p /tmp/shots && defaults export io.github.coachsteff.agentshade /tmp/before.plist
for pane in overlay quiet notify look agents general about; do for look in light dark; do
  build/Agentshade.app/Contents/MacOS/Agentshade -snapshotSettings /tmp/shots/$pane-$look.png -settingsPane $pane -snapshotAppearance $look
done; done
defaults export io.github.coachsteff.agentshade /tmp/after.plist && cmp /tmp/before.plist /tmp/after.plist
```

Look at each picture beside a `screencapture -l` of the same window: the sidebar drawn with the pane selected, labels and controls readable.

### The website's story

"From first agent to last" is four frames, each made with `--size 2400x1500 --theme space --text readable --vault <made-up vault>`:

1. `--agents agentshade`
2. `--agents "agentshade,invoice-service"`
3. `--agents "agentshade,invoice-service,Draft newsletter"`
4. the same three, all in `--done` as well

They are resized to 2000 px WebP as `website/img/hero-1.webp` to `hero-4.webp`.

### The website's live top picture

`website/shade.js` draws everything that moves itself, and adds still layers made by the app. All of them use:

```bash
--size 2400x1500 --theme space --text readable --vault <made-up vault> --time 819564600
```

| Files in `website/img/` | Made with | Saved as |
|---|---|---|
| `shade-base.webp` | `--layer base` | cwebp `-q 80` |
| `shade-twinkle0.webp` to `shade-twinkle3.webp` | `--layer twinkle0` to `twinkle3` | cwebp `-lossless` |
| `shade-icons.webp` | `--layer icons` | cwebp `-lossless` |
| `hero.jpg` | the whole scene at `--phase 40`, the live picture's first frame | JPEG quality 78 |

**The made-up vault** is a folder `Notebook` under `/private/tmp`. It holds Journal, Ideas, Garden, Recipes and Reading with 80, 30, 22, 18 and 11 notes, some linking to each other. All were written 1 to 21 hours before that time, so they shine a little brighter without flaring.

**To compare a frame**, open the page with `#shade-at=s` in its address and hold it against `--time 819564600+s --phase 40+s`.

### The press kit's screenshots

Five pictures in `website/press/`, all with the made-up vault above. The first four use `--size 2880x1800 --time 819564600` and are saved as JPEG:

1. `agentshade-1-working.jpg`: `--theme space --text readable --phase 40`
2. `agentshade-2-runes.jpg`: `--theme lore --text runes --phase 55`
3. `agentshade-3-one-done.jpg`: `--theme grid --text readable --phase 40 --agents "agentshade,invoice-service,Draft newsletter" --done "invoice-service"`
4. `agentshade-4-all-done.jpg`: `--theme aurora --text readable --phase 70`, every working sample agent in `--done`
5. `agentshade-5-explore.png`: `--explore` with `--select session:demo-codex-invoice-service --theme ocean`

To keep your saved settings out of the picture, set `CFFIXED_USER_HOME` to an empty folder. The page shows 1200 px WebP copies, `website/img/press-1.webp` to `press-5.webp`. Then run `tools/press-kit.sh`.

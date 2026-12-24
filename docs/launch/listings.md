# Directory and list submissions (B-037)

Made with the global skill `product-listings` (places in its `places.md`), on the model of Dayshade's `docs/launch/listings.md` (B-062). All rules were re-read on 23 December 2026 on the place itself, unless a line says otherwise. Free plans only, from Steff's own accounts, nothing paid.

## Status

| Place | Status | Link or next step |
|---|---|---|
| awesome-mac (jaywcjlove) | Pull request opened | https://github.com/jaywcjlove/awesome-mac/pull/6529 |
| awesome-swift-macos-apps | Accepted: merged 24 December 2026 | https://github.com/jaywcjlove/awesome-swift-macos-apps/pull/437 |
| macos-apps (gendotnew) | Pull request opened | https://github.com/gendotnew/macos-apps/pull/407 |
| mac-apps (jeffreyjackson) | Pull request opened; link check fails on 5 links already in the list (commented) | https://github.com/jeffreyjackson/mac-apps/pull/204 |
| awesome-swiftui | Pull request opened | https://github.com/onmyway133/awesome-swiftui/pull/137 |
| awesome-mac (abordage) | Accepted: merged 23 December 2026 | https://github.com/abordage/awesome-mac/pull/125 |
| Mac-Menubar-Megalist | Issue opened | https://github.com/SKaplanOfficial/Mac-Menubar-Megalist/issues/166 |
| open-source-mac-os-apps | Not eligible: needs 5 stars (1 today) | Entry prepared below; open when the repository has 5 stars |
| awesome-swift (matteocrippa) | Not eligible: needs 15 stars | Weekly watch |
| awesome-mac-open-source (simonsruggi) | Not eligible: needs 10 stars and a repository 30 days old (27 December 2026) | Weekly watch |
| awesome-open-source-mac-apps (onmyway133) | Not eligible: needs 1,000 stars | Weekly watch |
| awesome-macOS (iCHAIT) | Skipped: only collaborators may open pull requests | |
| AlternativeTo | Submitted, pending review | https://alternativeto.net/software/agentshade/about/ (visible only to Steff until approved) |
| MacUpdate | Submitted, pending review | No public URL yet; e-mail on approval |
| MacBase | Submitted, in review | https://macbase.app/submit/cmy09ebcl0000tq4l2imc3vtv |
| Mac App Supply | Submitted, pending review | No public URL yet; e-mail on approval |
| MacNative | Parked: no app Steff uses among this week's launches (21 to 27 December) | Retry from 28 December, https://macnative.io/submit |
| Product Hunt | Launch, not a listing: 2 January 2027 (`product-launch`) | |

## Listed on (website footer)

The footer of `website/index.html` and `website/press/index.html` gets a "Listed on" row (B-059) once the first listing is public: the place's official badge saved into `website/img/` (the site loads nothing from other sites), otherwise a plain text link. Then `./test.sh`, `tools/deploy-website.sh` and `--check`.

- Listed since: MacBase (23 December 2026, badge, live). awesome-swift-macos-apps and abordage/awesome-mac (accepted 24 and 23 December 2026): plain links prepared on local branch site/listed-on, not deployed, waiting for Steff's yes.

## Facts used

Checked against [README.md](../../README.md), [PRODUCT.md](../../PRODUCT.md), https://agentshade.coachsteff.live, the GitHub release list and the Homebrew cask on 23 December 2026.

- Name: Agentshade, version 1.9.2, free, GPL-3.0-or-later (the CoachSteff name and signature are reserved, [TRADEMARKS.md](../../TRADEMARKS.md))
- macOS 15 Sequoia or later, Apple silicon, Swift and SwiftUI, signed and notarized, about 3.4 MB
- Website: https://agentshade.coachsteff.live
- Repository: https://github.com/CoachSteff/agentshade
- Download: https://github.com/CoachSteff/agentshade/releases/latest/download/Agentshade.dmg (redirects to v1.9.2)
- Homebrew: `brew install --cask coachsteff/tap/agentshade`
- Developer: Steff Vanhaverbeke (CoachSteff)
- Price: free. No in-app purchases, no account.
- A menu bar app (status item) with an idle screen over every display.

## Listing texts

**Name:** Agentshade

**Tagline (48 characters):** An idle screen that shows your AI agents at work

**One sentence:** Agentshade is a free, open-source Mac app that covers your screen, when you step away, with a slowly turning map of every AI agent session at work: the app it runs in, the model it talks to and what it is doing right now.

**Description:**

Agentshade is an idle screen that shows your AI agents at work. Step away while Claude Code, Codex, Cursor or Craft Agents are busy, and it covers your displays with a slowly turning, glowing map: models circle a core, the apps that drive them circle the models, and every live session says what it is doing.

- Knows by itself when Claude Code, Codex, Craft Agents, Antigravity, Gemini CLI, Cursor, opencode, Mistral Vibe, Aider and Yab are working. No hooks or plug-ins.
- Click a session to see its project, the current tool and the tokens it used.
- Draws a Markdown folder, such as an Obsidian vault, as a night sky.
- Seven themes, and names in runes, Braille or Ogham so passers-by cannot read them.
- Only reads, and what it reads never leaves your Mac. It stays away during calls and presentations.

Free and open source (GPL-3.0-or-later). For macOS 15 or later on Apple silicon. Signed and notarized.

**What makes it native:** written in Swift and SwiftUI, a menu bar app that draws over every display at screen-saver level, with no third-party dependencies and no network use except an optional update check.

**Category:** Developer Tools, or Productivity / Utilities where the place has no developer category.

**Tags:** AI agents, Claude Code, Codex, developer tools, idle screen, screen saver, menu bar, open source

**Alternative to (AlternativeTo, MacBase):** to be chosen on the form from what the place lists. Candidates: Claude Code usage monitors (ccusage, Claude Usage Tracker), screen savers (Aerial).

## Pictures

All show sample agents and a made-up notes folder (README and press kit say so). Checked by looking at them on 23 December 2026.

| Use | File | Raw URL |
|---|---|---|
| Icon (square, 1024) | `Resources/icon-1024.png` | https://raw.githubusercontent.com/CoachSteff/agentshade/main/Resources/icon-1024.png |
| 1 Deep Space, seven agents | `docs/images/space.jpg` | https://raw.githubusercontent.com/CoachSteff/agentshade/main/docs/images/space.jpg |
| 2 Elder Lore, runes | `docs/images/lore.jpg` | https://raw.githubusercontent.com/CoachSteff/agentshade/main/docs/images/lore.jpg |
| 3 Neon Grid | `docs/images/grid.jpg` | https://raw.githubusercontent.com/CoachSteff/agentshade/main/docs/images/grid.jpg |
| 4 Northern Lights | `docs/images/aurora.jpg` | https://raw.githubusercontent.com/CoachSteff/agentshade/main/docs/images/aurora.jpg |
| 5 Explore, one session selected | `docs/images/explore.jpg` | https://raw.githubusercontent.com/CoachSteff/agentshade/main/docs/images/explore.jpg |
| Cover 1200x630 | `website/img/og.jpg` | https://agentshade.coachsteff.live/img/og.jpg |

The screenshots are 1600x1000 JPG; the press kit has 2880x1800 versions.

## Lists (23 December 2026)

Rules re-read on each list; duplicate check (README, issues, pull requests) found no Agentshade entry anywhere. Every submission says "I am the developer of Agentshade." and adds one entry. Sent with `gh` as CoachSteff from forks under CoachSteff (the abordage fork is named `abordage-awesome-mac`, because `awesome-mac` is the jaywcjlove fork).

| Place | Section | Entry |
|---|---|---|
| [awesome-mac](https://github.com/jaywcjlove/awesome-mac) | AI Tools, between AgentBox and Agenttrace, in README, zh, ja, ko and pt (translations machine-made, the pull request says so) | `* [Agentshade](https://agentshade.coachsteff.live) - Open-source idle screen that maps your running Claude Code, Codex, Cursor and other AI agent sessions and shows what each is doing when you step away. [![][OSS]](https://github.com/CoachSteff/agentshade) ![][FREE] ![][NAT]` |
| [awesome-swift-macos-apps](https://github.com/jaywcjlove/awesome-swift-macos-apps) | AI Agent Monitoring (README) and AI 代理监控 (README.zh), after Agent Companion | `- [Agentshade](https://github.com/CoachSteff/agentshade) <stars badge> - Idle screen that maps running Claude Code, Codex and other AI agent sessions and shows what each is doing when you step away.` |
| [gendotnew/macos-apps](https://github.com/gendotnew/macos-apps) | Dev tools, after AgentGrid | `- [Agentshade](https://agentshade.coachsteff.live) - Idle screen that maps your running AI agent sessions (Claude Code, Codex, Cursor and more) and shows what each is doing. Free and open source.` |
| [jeffreyjackson/mac-apps](https://github.com/jeffreyjackson/mac-apps) | AI and LLM, first (alphabetical) | `- [Agentshade](https://github.com/CoachSteff/agentshade) - Idle screen that maps your running Claude Code, Codex and other AI agent sessions and shows what each is doing.` |
| [awesome-swiftui](https://github.com/onmyway133/awesome-swiftui) | Open source apps > macOS, at the end | `- [Agentshade](https://github.com/CoachSteff/agentshade) - Idle screen that maps every AI agent session at work (Claude Code, Codex, Cursor and more) and shows what each is doing; click a session for its details. SwiftUI and AppKit; GPL, free, macOS 15+ on Apple silicon.` |
| [abordage/awesome-mac](https://github.com/abordage/awesome-mac) | `repositories.yaml`, Developer Tools > Developer Utilities, between Clipy/KeyHolder and cordwainersmith/Claudoscope | `description: "Shows your running AI agent sessions as a map when you step away"` (68-character limit at 1 star) |
| [Mac-Menubar-Megalist](https://github.com/SKaplanOfficial/Mac-Menubar-Megalist) | Developer Utilities (issue) | `\| [Agentshade](https://github.com/CoachSteff/agentshade) \| Idle screen that maps your running AI agent sessions (Claude Code, Codex, Cursor and more) and shows what each is doing when you step away \| [Steff Vanhaverbeke](https://github.com/CoachSteff) \| Free, open source (GPL-3.0-or-later) \|` |

### Waiting for stars

| Place | Threshold | Agentshade today |
|---|---|---|
| [open-source-mac-os-apps](https://github.com/serhii-londar/open-source-mac-os-apps) | 5 stars | 1 |
| [matteocrippa/awesome-swift](https://github.com/matteocrippa/awesome-swift) | 15 stars | 1 |
| [simonsruggi/awesome-mac-open-source](https://github.com/simonsruggi/awesome-mac-open-source) | 10 stars and 30 days old (from 27 December 2026) | 1 |
| [onmyway133/awesome-open-source-mac-apps](https://github.com/onmyway133/awesome-open-source-mac-apps) | 1,000 stars | 1 |

Entry for `open-source-mac-os-apps` `applications.json` once it has 5 stars (sorted by title, among the A entries; check the neighbours then):

```json
        {
            "categories": [
                "developer-tools",
                "menubar",
                "utilities"
            ],
            "icon_url": "https://raw.githubusercontent.com/CoachSteff/agentshade/main/Resources/icon-1024.png",
            "languages": [
                "swift"
            ],
            "official_site": "https://agentshade.coachsteff.live",
            "repo_url": "https://github.com/CoachSteff/agentshade",
            "screenshots": [
                "https://raw.githubusercontent.com/CoachSteff/agentshade/main/docs/images/space.jpg",
                "https://raw.githubusercontent.com/CoachSteff/agentshade/main/docs/images/lore.jpg",
                "https://raw.githubusercontent.com/CoachSteff/agentshade/main/docs/images/explore.jpg"
            ],
            "short_description": "Idle screen that maps your running AI agent sessions and shows what each is doing when you step away.",
            "title": "Agentshade"
        }
```

Check that `developer-tools` is an existing category in that file before opening; use the pull request template there, ticking "at least 5 stars" only when it is true.

## Directory submissions (23 December 2026)

Sent from Steff's own accounts in Yab, free plans only, with the listing texts above. Nothing paid, no account created, nothing upvoted. Product Hunt not touched.

### AlternativeTo: submitted, pending review

- URL: https://alternativeto.net/software/agentshade/about/ (only Steff can see it until approved; do not share it yet)
- Short description: the one sentence. Full description: the description text. Licence GPL-3.0, source URL the repository, price Free, platform Mac (note "macOS 15 or later, Apple silicon"), release date 15 December 2026 (v1.0.1), Homebrew cask `coachsteff/tap/agentshade`
- Tags: screensaver, claude-code-monitoring, ai-agents-monitoring, menu-bar-app, developer-tools, idle-screen. Category: Development. "ai-agents" left out: that tag makes the app an "AI Agent" app type, which Agentshade is not
- Feature: Sits in the menu bar (from the menu-bar-app tag)
- Alternative to: Agent Activity Monitor, Codenotch (both show whether coding agents are working on a Mac)
- Pictures: icon and screenshots 1 to 5 by raw GitHub URL
- Note to reviewers: "I am the developer of Agentshade."
- Priority review not bought

### MacUpdate: submitted, pending review

- Confirmation page: "Received today, in review queue, standard review, in order received"; e-mail on approval. More than 1,700 submissions a month
- Version 1.9.2, developer "Steff Vanhaverbeke (CoachSteff)", support URL the feedback forms, price blank (their rule for free apps), system requirements "macOS 15 or later, Apple silicon", version changes from the 1.9.2 changelog
- Short description: the tagline. Description: the description text as HTML, "Free and" cut (no pricing words)
- Pictures: icon and the five press-kit screenshots (2880x1800 and 1800x1125)
- Note to reviewers: "I am the developer of Agentshade. It is free and open source (GPL-3.0-or-later)."
- Fast track ($10 first year) not bought

### MacBase: submitted, in review

- Owner page: https://macbase.app/submit/cmy09ebcl0000tq4l2imc3vtv
- Drafted from the repository link, then corrected: tagline, description, developer "Steff Vanhaverbeke (CoachSteff)", notarized switched on, demo film as video. Free, macOS 15 Sequoia or later, native, open source, works offline
- Categories: AI Agents (main), Coding Agents, Menu Bar & Notch. Alternative to: CodexBar (their draft)
- Pictures: the draft took Steff's GitHub avatar as the icon; replaced with the app icon. Screenshots: the five press-kit pictures
- Badge optional, not added

### Mac App Supply: submitted, pending review

- Category Dev, pricing "Open source", short description the tagline, long description the description text, website https://agentshade.coachsteff.live
- Pictures: cover `website/img/og.jpg` (1200x630), icon, gallery: press-kit screenshots 1, 3, 4 and 5
- "Thank you! Your app is in the review queue", e-mail once approved. Featured placement ($100) declined with "No thanks, submit normally"
- Public pages live at `/app/<slug>` (not `/apps/`); https://macapp.supply/app/agentshade says "App not found" until approval

### MacNative: parked

- The form opens only after upvoting 3 of the week's launches, and the free plan needs their badge on the website. None of the ten launches of 21 to 27 December is on Steff's used-apps list. Nothing upvoted, nothing sent
- Next step: the weekly watch looks again from Monday 28 December

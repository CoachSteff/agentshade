---
title: Backlog — agentshade
project: agentshade
next_id: 73
last_groomed: 2026-12-15
---

## Doing
### B-062 Measure Agentshade's CPU use with the shade up on a quiet Mac  `P2`
- Added: 2026-12-23 · source: B-035 review by lead 261223-bold-nova: the only shade-up run (v1.9.2, ~86% of one core) was made at load average ~50 and contradicts docs/ARCHITECTURE.md ("about a quarter of one core at 30 fps")
- Done when: (1) the v1.9.2 (or current) release build measured with the shade up and down, three runs each of 120 s process CPU time after a 40 s warm-up, at load average below 5, on the M2 Max with two displays, method as in docs/faq.md; (2) frame rate during the shade-up runs checked (no dropped frames) or the limit stated; (3) docs/faq.md, the website #faq answer and docs/ARCHITECTURE.md "Performance" give the same figure; (4) the run takes Steff's go-ahead first, since the shade covers her screens, and /tmp/agentshade-app.lock.
- Notes: B-035 worker's measurement and recipe: session 261223-ruby-sparrow hand-back (bundle id ...b035test, CFFIXED_USER_HOME, ps -o cputime). Shade down measured 0.46% and 0.43%.
- Evidence (lead 261223-vivid-breeze, 23 Dec 2026 21:01, read-only, reported by orchestrator 261223-brisk-oasis): Steff's own copy /Applications/Agentshade.app is version **1.8.0** (not 1.9.2), pid 2453, up 10 h 40 min, `ps` 98% then 150% CPU, RSS 2.9 GB, HID idle 841 s (so the shade was most likely up), load average 22 to 37 with about 135 agent processes. `sample 2453 3` (1354 samples per thread; saved in session 261223-vivid-breeze data/agentshade-1.8.0-sample-2026-12-23-2101.txt): main thread about half its samples in Core Animation commit drawing text, RenderBox render_glyphs, CGGlyphBuilderLockBitmaps, with strike_key_equal (985 samples top of stack) inside a linear CFDictionary bucket search, which points to a glyph strike cache that keeps growing (fits the 2.9 GB); scan queue `agentshade.scan` about half its samples in AgentMonitor.tick, TranscriptScanner.scan and TranscriptScanner.files (getattrlist/getattrlistbulk), i.e. walking transcript folders. Not checked: whether 1.9.2 behaves the same, and whether the glyph cache grows without the shade up. Nothing restarted or killed. Steps for the measurement: run on 1.9.2, and watch RSS over hours with the shade up as a second criterion.
- Promoted: 2026-12-23 · by: 261223-vivid-breeze (orchestrator 261223-brisk-oasis, 21:14: measure 1.9.2 with the shade up for at least an hour with demo agents, fix on a branch if the glyph cache or scan loop is confirmed, no release)
- Notes (lead, 21:30): criterion (4) is met as the orchestrator decided inside Steff's grant: the test copy shows its shade only after 150 s without input and quits at the first key press or mouse move, as in the B-035 recipe; Steff's running 1.8.0 is not touched.
- Started: 2026-12-23
- Sprint: 261223-vivid-breeze · worker: 261223-bright-current · attempt: 1 · model: claude-opus-5-6 (strong: profiling a rendering leak with no tests to lean on; B-035 run inconclusive) · branch b062
- Review (lead, 23:35): attempt 1 (09937e6 on b062): measurement passes (61.5 min shade up on 1.9.2: main thread saturated after ~7 min, 107-110% CPU, 30 to 2.4 fps by minute 16; glyph lookup 29% to 93% of main thread; RSS 618 to 646 MB then flat, the 2.9 GB of 1.8.0 not reproduced; scan 170 ms per 2 s tick with 14,500 made-up sessions). Fix measured at 44% CPU, 30 fps, 96 MB, scan 52 ms; ./test.sh 588. Failed on scan results: the new FolderWalk does not follow symbolic links (lead test: linked root finds 0 files, real root 1; the old walk followed links). Attempt 2 at the same tier (strongest available).
- Sprint: 261223-vivid-breeze · worker: 261223-bright-current · attempt: 2 · model: claude-opus-5-6 · branch b062
- Review (lead, 23:45): attempt 2 (8888b5d) passes. Lead was wrong in attempt 1's review: 1.9.2 does not follow a linked root either (lead ran /private/tmp/b062-links/old: 0 files through the link, as the new walk); worker compared old and new on five link cases, all equal, with tests (Tests/FolderWalkTests.swift:41-45, :72). Scan 164-172 ms to 49-52 ms CPU per scan with 14,500 made-up sessions. Lead viewed before/after renders (lore runes, live crop): no visible difference. Merged into sprint/agentshade-launch (73d1f5c, not main, not pushed); ./test.sh 595 passed. CHANGELOG Unreleased Fixed line and ARCHITECTURE file table added. Still open for done: (1) the three-run 120 s measurement at load below 5 and (3) the same figure in docs/faq.md, website #faq and ARCHITECTURE "Performance" (website needs a deploy grant); measured so far 42 to 44% of one core with the fix, two displays, 30 fps, load 3 to 8 (docs/performance-2026-12-23.md). Release waits for Steff's yes.

### B-044 Prepare the Product Hunt gallery and thumbnail for Agentshade  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22): Product Hunt launch Saturday 2027-01-02 09:01, scheduled up to 30 days ahead
- Done when: (1) a thumbnail and gallery images in the sizes Product Hunt asks for on the day they are made (recorded here with the source), made with demo agents and a made-up vault, never Steff's own sessions or settings; (2) the demo video of B-033 as the first gallery item; (3) name, tagline (the one tagline of B-029, shortened only if the limit requires) and description saved in `docs/launch/product-hunt.md`, the text going through the CoachSteff.live Studio.
- Notes: after B-033. Steff makes her own personal Product Hunt account; scheduling the launch is not part of this item.
- Checked: 2026-12-22, new.
- Promoted: 2026-12-23 · by: 261223-vivid-breeze (scope set by orchestrator 261223-brisk-oasis)
- Notes (lead 261223-vivid-breeze, 23 Dec 2026): no Product Hunt post exists yet (Steff, 18:35); she creates and schedules it herself on 2 Jan 2027 09:01 Brussels. Outcome test: Steff fills in the form from `docs/launch/product-hunt.md` and the gallery folder without writing or making anything. Readiness report: product-studio `docs/reports/2026-12-23-product-hunt-readiness.md`. Never a first comment or reply in the file (B-070 holds facts only). No Agentshade campaign exists in the CoachSteff.live Studio, so `campaign check-post` cannot run: the text route is steff-writer `voice_check.py`, then the brand-voice and quality-control checks by a second agent.
- Started: 2026-12-23
- Sprint: 261223-vivid-breeze · worker: 261223-prime-marble · attempt: 1 · model: claude-opus-5-6 · branch b044
- Progress (lead, 23 Dec 2026 18:55): merged b044 (a8a3f57). (1) passes: docs/launch/product-hunt/ thumbnail.png 240x240 PNG and 01 to 05 at 1270x760 PNG (sips), Product Hunt's "Build your product page" help article read 23 Dec 2026 (logo 240x240 up to 2 MB, images 1270x760, name 40, tagline 60, description 500, 3 launch tags, video by link only); lead looked at all six: sample agents and the made-up vault only. (3) passes: product-hunt.md with counts and sources; voice_check PASS, publish gate PASS 97 high 0, brand-voice read by lead: no violations; marked as depending on B-071. ./test.sh 567 passed on merged main. Open: (2) Product Hunt takes video only as a YouTube (or Loom, Arcade, Supademo) link; the film is on no host, an upload is public, so it waits for Steff via the orchestrator.
- Progress (lead, 23 Dec 2026 19:10, orchestrator finding from Product Studio's report): description narrowed to "Click a session for details, with tokens for Claude Code and Codex." (495/500; tokens only for Claude Code, Codex and Agent SDK transcripts, docs/settings.md:40); voice_check PASS, gate 97 high 0; private notes line corrected the same way. Steff's checklist now names the GitHub About line (still the older tagline; public, hers to change). Same wide wording remains in PRODUCT.md:23-24, website/index.html:155 and listings.md:61, not changed here.
- Progress (lead, 19:15, orchestrator 19:04): PRODUCT.md:22-23 narrowed the same way (voice_check PASS on the changed lines; the file's unchanged line 24 keeps an ASCII-quote finding from before); website/index.html:155 and the sent listing texts added to Steff's checklist as waiting for a deploy grant, not changed.
- Progress (lead, 21:15, orchestrator 21:14): film question 2 decided inside the grant: an agent rechecks the film's first ~7 s at full size for readable private text; a version without that opening is cut only if it finds something. Steff's rule of 13 Nov 2026: no cloned-voice video on YouTube, so the film may not go there; the orchestrator puts the alternatives to her.
- Sprint: 261223-vivid-breeze · worker: 261223-silver-finch (film opening recheck) · attempt: 1 · model: claude-opus-5-6 · branch b044-film
- Progress (lead, 21:25): recheck found no name, client, e-mail, title, path or key readable, but real work content is readable in the live film's first 7 s (a chat about building a publishing part with Steff's answer; four sprint questions naming unreleased views; prompts for her hobby projects; a cut-off "coachsteff-li" folder); last trace at 6.98 s. Lead viewed a crop at 4.5 s: the publishing chat and her answer are plainly readable. No-intro cut on branch b044-film (43073a3, NOT merged, because deploy-website.sh copies all of website/): agentshade-demo-nointro.mp4 36.6 s, sha1 83c2d068, opens on "Step away from your Mac" with a 0.65 s fade from black, captions shifted -6.4 s; lead viewed its frame at 1.0 s: map only. The live film and the press kit zip are unchanged; replacing them needs a deploy grant. Note: the demo agent "invoice-service" shares its name with a real local repo of Steff's (in both films and the poster).

## Ready

### B-037 Prepare directory and list submissions for Agentshade  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22); mirrors Dayshade B-062
- Done when: (1) `docs/launch/listings.md` holds per place (AlternativeTo, MacUpdate, MacBase, Mac App Supply, MacNative, Mac Menu Bar, MacAIApps, open-source-mac-os-apps, awesome-mac, awesome-claude-code) its rules, the listing text and the screenshots it needs; (2) the awesome-list pull requests are drafted against each list's contributing rules, and awesome-claude-code gets its submission as an issue, as that list asks; (3) the pull requests and the issue opened under Steff's GitHub account and the directory listings submitted, each with its link recorded here; (4) the listing texts go through the CoachSteff.live Studio.
- Notes: Steff (2026-12-22) allows agents to open pull requests under her GitHub account. A sign-up that needs a new account or a captcha: hand that one step to Steff, then continue.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Notes (Steff, 23 Dec 2026 10:32, via orchestrator 261222-airy-grove): Steff accepted the MacNative free plan's badge requirement. Upvote gates are met only by upvoting apps Steff really uses, from a local inventory of her Mac that is never published. Each accepted listing triggers B-059 (the website's "Listed on" row).
- Progress (23 Dec 2026, session 261223-pearl-crystal, skill product-listings): pack and status in docs/launch/listings.md; 6 list pull requests and 1 issue opened; AlternativeTo, MacUpdate, MacBase and Mac App Supply submitted (free); MacNative parked (no launch Steff uses). Open: (3) until the lists answer; the weekly listings watch follows up. Not in places.md, so not done: Mac Menu Bar, MacAIApps, awesome-claude-code.

## Open
### B-072 Follow linked folders when looking for sessions  `P3`
- Added: 2026-12-23 · source: B-062 review (lead 261223-vivid-breeze): 1.9.2 and the B-062 walk both skip a harness root that is a symbolic link (e.g. ~/.claude/projects) and linked project folders inside it; only a linked ~/.claude itself works
- Done when: (1) a linked root and linked project folders are followed; (2) a folder reached twice (link and real path) lists its sessions once; (3) loops of links end; (4) tests in Tests/FolderWalkTests.swift for each case; (5) scan time with 14,500 sessions stays within 10% of B-062's 49-52 ms.
- Notes: test folders from B-062: /private/tmp/b062-links (old and new walk binaries).

### B-069 Align the About window's one-liner with the site  `P3`
- Added: 2026-12-23 · source: Steff, 23 Dec 2026 15:34 (answer 2b, via orchestrator 261223-steady-tulip): the one-liner is now "An idle screen that shows your AI agents at work."; the site, README, PRODUCT.md and press page carry it since 927942b
- Done when: (1) `AboutInfo.tagline` in Sources/AboutInfo.swift reads "An idle screen that shows your AI agents at work."; (2) any test or doc that quotes the old About line updated; (3) shipped in the next regular release, no release made for this alone; (4) ./test.sh passes.
- Notes: tools/demo-video/titles.html (the film's end card) keeps the old wording until the film is re-cut.
### B-059 Add a "Listed on" row to the website footer  `P2`
- Added: 2026-12-23 · source: Steff, 10:32 via orchestrator 261222-airy-grove (worded for all apps): "let's mention all platforms that list the apps".
- Done when: a small "Listed on" row in the website footer names and links every directory or list that has actually accepted Agentshade, using the official badge where the directory offers one and a plain link otherwise; an entry is added only once its listing is live. The row shows only live listings, each link opens the listing, checked at 1440 and 390 px, light and dark, then deployed.
- Notes: triggered by each accepted listing from B-037 and B-046. No build until the first listing is live.
- Progress (23 Dec 2026, Steff "ASAP"): MacBase is live (https://macbase.app/apps/agentshade); its official badge, self-hosted in website/img/ (light and dark SVG, no request to macbase.app), links there with ?ref=badge in a "Listed on" footer row. Checked at 1440 and 390 px, light and dark. Press "Check my site" on the MacBase listing to verify. Add further listings to the same row.

### B-045 Make the changelog easy to read for launch visitors  `P3`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22): "een onrustige changelog" is one of the weak spots
- Done when: (1) every released version in CHANGELOG.md opens with one plain sentence on what it brings a user; (2) website-only and tooling entries sit under one clearly named heading per version, after the user-facing ones; (3) no version number, date or release link changes, and the GitHub release notes are left as they are.
- Notes: before 2027-01-02 if time allows.
- Checked: 2026-12-22, new.

### B-046 List Agentshade on Peerlist, Uneed and DevHunt the week after Product Hunt  `P3`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22), channel table: calmer launch boards, optional, the week after Product Hunt
- Done when: (1) each board's rules checked and recorded in `docs/launch/listings.md`, skipping any board that forbids AI-written submissions; (2) listings submitted between 2027-01-04 and 2027-01-08 under Steff's account, each link recorded here; (3) the listing texts go through the CoachSteff.live Studio.
- Notes: optional. A sign-up that needs a new account or a captcha: hand that one step to Steff, then continue.
- Checked: 2026-12-22, new.
- Notes (Steff, 23 Dec 2026 10:32, via orchestrator 261222-airy-grove): Steff accepted the MacNative free plan's badge requirement. Upvote gates are met only by upvoting apps Steff really uses, from a local inventory of her Mac that is never published. Each accepted listing triggers B-059 (the website's "Listed on" row).

### B-039 Submit Agentshade to the official Homebrew cask  `P3`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22); mirrors Dayshade B-061
- Done when: (not yet defined)
- Notes: Homebrew requires 75 stars (225 when self-submitted) and a repo older than 30 days; goal for after the launch. The own tap already works.
- Checked: 2026-12-22, new.

## Blocked

## Done
### B-071 Propose the launch story for Agentshade  `P1`
- Added: 2026-12-23 · source: orchestrator 261223-brisk-oasis, 18:41: the product-launch skill wants a story Steff approved before launch copy; none exists for Agentshade
- Done when: (1) `docs/launch/story.md`, one page, plainly headed as a proposal awaiting Steff's yes, with four parts (for whom, the problem, what we say, what we show), each line sourced from PRODUCT.md, the website or Steff's launch plan in Craft (linked, not copied); (2) a "Depends on this story" list naming every launch text made from it (docs/launch/product-hunt.md, docs/launch/private notes of B-070, links.md needs no story); (3) a blank "Approved by Steff on" line that only Steff fills; (4) English, no em dashes, voice_check.py PASS; (5) ./test.sh passes.
- Notes: Steff approves, through the orchestrator, as one question. B-044 and B-070 texts are marked as depending on it.
- Started: 2026-12-23
- Sprint: 261223-vivid-breeze · worker: 261223-true-twilight · attempt: 1 · model: claude-sonnet-5-6 · branch b071
- Done: 2026-12-23 · evidence (lead): docs/launch/story.md, 38 lines, headed "Proposal, not approved", for whom / problem / what we say / what we show, each line sourced; "Depends on this story" lists product-hunt.md, the B-070 notes, later posts and the already public film and site, with the new-yes rule; "Approved by Steff on: (empty)"; voice_check PASS, gate 92 high 0 (worker); ./test.sh 567 passed on merged main. The launch plan was not found in Craft; the worker used Steff's local copy in Downloads and names it by title only. Steff's approval goes through the orchestrator (261223-brisk-oasis).
- Changelog: none, documentation only

### B-043 Give each launch channel its own tagged link to the website  `P2`
- Added: 2026-12-22 · source: Steff, launch plan "Lanceerplan Agentshade en Dayshade (herzien)" (2026-12-22), section Meten: UTM links per channel following the existing convention
- Done when: (1) `docs/launch/links.md` lists one link to https://agentshade.coachsteff.live per channel (Product Hunt, LinkedIn, X, Bluesky, r/ClaudeAI, r/ClaudeCode, the directories and awesome lists of B-037, the press kit), tagged per Steff's existing UTM convention (found in LeftBrain or asked once, never invented); (2) `tools/launch-stats.sh` counts page views per `utm_source` from the site log; (3) the links open the site with no redirect and no third-party script.
- Notes: before 2027-01-02. Visitor log without IPs already in place (B-031).
- Checked: 2026-12-22, new.
- Promoted: 2026-12-23 · by: 261223-vivid-breeze (scope set by orchestrator 261223-brisk-oasis)
- Notes (lead 261223-vivid-breeze, 23 Dec 2026): convention from LeftBrain `_CONTEXT/coachsteff/growth-measurement.md` and Studio `docs/utm/en.md`: `utm_source` channel id, `utm_medium` social|video|email|partner|qr, `utm_campaign` `agentshade-launch-2027-01` (lead's slug, in the convention's `<name>-YYYY-MM` form), optional `utm_content`; lower case, hyphens. Nothing public in this run: links already in submitted listings and pull requests stay as they are. Lead check 18:50: a tagged link to the home page answered 200 with no Location header.
- Started: 2026-12-23
- Sprint: 261223-vivid-breeze · worker: 261223-pure-owl · attempt: 1 · model: claude-sonnet-5-6 · branch b043
- Done: 2026-12-23 · evidence (lead): docs/launch/links.md, 24 tagged links (Product Hunt, LinkedIn, X, Bluesky, r/ClaudeAI, r/ClaudeCode, 17 lists and directories, press kit), convention and sources in its head; lead curl of all 24 with UA "B-043 lead check": 24 x 200, empty redirect; worker grep of index and press pages: nothing loaded from another host, no Set-Cookie; tools/launch-stats.sh prints "Site page views per utm_source" (lead run 18:47: (none) 88), read-only, values sanitised, our own check UAs excluded; AGENTS.md:15 updated; ./test.sh 567 passed on merged main. Merge of b043 (c136aa1).
- Changelog: none, tooling and documentation only

### B-070 Private notes for Steff's first Product Hunt comment  `P2`
- Added: 2026-12-23 · source: orchestrator 261223-brisk-oasis kickoff (Steff's decisions of 23 Dec 2026, 18:28 and 18:35): Steff writes her first Product Hunt comment herself; give her facts and story points only.
- Done when: (1) a git-ignored file `docs/launch/private/product-hunt-comment-notes.md` (ignored by `.gitignore`, `git check-ignore` confirms) holds facts and story points as short fragments, each with its source (PRODUCT.md, README, website, CHANGELOG, the film's voice-over), never a full sentence or paragraph she could paste, and nothing in her name; (2) it covers: why she built it, what it does in one line, what it reads and never sends, the platforms and price, how it was built (agents, backlog), how people can take part (feedback repo), the links (tagged Product Hunt link from B-043) and the questions visitors are likely to ask with the fact that answers each; (3) Product Hunt's commenting guidelines (no AI-written comments) linked at the top, read on the day; (4) no number that is not checked on the day it is written (version, test count stated as evergreen as on the site).
- Notes: product-launch skill: "Never write a Product Hunt comment or reply for Steff, not even as a draft." Dayshade's `docs/launch/product-hunt-draft.md` contains a full first comment: reported to the orchestrator, not copied.
- Promoted: 2026-12-23 · by: 261223-vivid-breeze
- Started: 2026-12-23
- Sprint: 261223-vivid-breeze · worker: 261223-fresh-flower · attempt: 1 · model: claude-sonnet-5-6 · branch b070
- Done: 2026-12-23 · evidence (lead): `git check-ignore -v` names .gitignore:6 `docs/launch/private/`; notes file (95 lines) lives only in the main checkout, never committed; fragments with file:line sources, no speaking-voice sentence, nothing addressed to Product Hunt; guidelines link read 23 Dec ("No LLMs or Chrome extensions please!"); depends-on-story line at top; dates checked by lead (first commit a75aade 2026-11-27, CHANGELOG 1.0.0 2026-11-27, 1.9.2 2026-12-23); ./test.sh 567 passed on merged main. Merge of b070.
- Changelog: none, documentation only

### B-068 Serve the demo film without its embedded subtitle stream  `P2`
- Added: 2026-12-23 · source: Studio orchestrator 261223-steady-tulip 15:19: the mp4 muxer flags an embedded subtitle stream as default, so Safari could show captions although the site (B-065) has them off.
- Done when: website/media/agentshade-demo.mp4 and the press kit copy are the Studio's file without the mov_text stream (sha1 b8f764b9); the page keeps Steff's settings (sound on, captions off, the vtt track without default); ./test.sh passes.
- Done: 2026-12-23 · evidence: ffprobe: h264 + aac only, 43.0 s; streamhash of video and audio identical to the privacy-checked a58455dc (so no new privacy pass needed); press kit rebuilt. captions.js left in place: without a track[default] it does nothing.
- Changelog: none, website only

### B-067 Bring Agentshade and the feedback repo onto the community model  `P1`
- Added: 2026-12-23 · source: Steff's briefing "Community model for Agentshade and Dayshade" (23 Dec 2026), via Studio orchestrator 261223-steady-tulip 15:19; skill `product-launch` (community-model.md). Before Product Hunt on 2 January 2027.
- Done when: the briefing's checks for Agentshade: the grep for "not accepted|closed without review|educational example|working example" hits only the history in CHANGELOG.md and BACKLOG.md; badges `feedback` and `authorship`; CONTRIBUTING.md "Taking part", README "Take part", docs/faq.md and the website say the same; `.github/PULL_REQUEST_TEMPLATE.md`; one Unreleased line in CHANGELOG.md; docs/settings.md and docs/where-it-looks.md link the harness recipe template; docs/launch/site-structure.md aligned; feedback repo: harness-agentshade.yml and scheme-dayshade.yml with the CC0 grant checkbox (confirmed by Steff 23 Dec 2026), README "Ways to take part", labels `harness`, `scheme`, `shipped`; press kit rebuilt; ./test.sh passes. Push, deploy and the labels wait for Steff's grant.
- Notes: copy used as written in the briefing; Agentshade wording: "under the licence" / "under its licence" (singular, no LICENSE-DOCS). The FAQ question replaces the old one in the site's #faq section (right after Open source); the Open source paragraph gets the link to the harness recipe template. Discussions "Show and tell" already exists. Labels script ready: session 261223-pearl-crystal data/feedback-labels.sh.
- Changelog: Unreleased, Changed

### B-066 Write PRODUCT.md for Agentshade  `P1`
- Added: 2026-12-23 · source: Steff 15:19 via Studio orchestrator 261223-steady-tulip: bring Agentshade into the product line (skills `product`, `product-launch`) before Product Hunt on 2 January 2027.
- Done when: PRODUCT.md in the repo root from `product/PRODUCT.template.md`, drafted from the README, website and docs/launch; open fields marked "<Steff>"; accent colour 7C6CFF; demo film = the one live now; linked from AGENTS.md. Steff reviews the draft.
- Done: 2026-12-23 · evidence: PRODUCT.md (62 lines) with one-liner = website tagline, audience, problem (the film's first line), three proof points from the film, facts, community (harness recipes, CC0 grant confirmed 23 Dec), metrics with sources, media, planned launch. Open for Steff: audience wording, metric targets, launch channels. Note: the tagline has 13 words, the skill asks for under 12.
- Changelog: none, documentation only

### B-065 Demo video sound on and captions off by default  `P2`
- Added: 2026-12-23 · source: Steff, 14:26 via orchestrator 261223-zesty-frost (website grant of 11:12); Dayshade lead makes the identical change
- Done when: (1) no `muted` and no `autoplay` on any <video> in website/index.html and website/press/index.html, preload="metadata" kept; (2) the captions <track> kept without `default`; (3) the demo figcaption reads exactly "With a voice-over by Steff. English captions are available in the player."; (4) in WebKit and Chromium the video plays with sound on the first press and shows no captions until chosen; (5) ./test.sh passes (press kit rebuilt if needed), deployed, deploy --check passes.
- Started: 2026-12-23
- Sprint: 261223-bold-nova · worker: lead (small website change) · attempt: 1 · model: claude-opus-5-5 · branch b065
- Done: 2026-12-23 · evidence (lead): live index and press pages have no `muted`, no `autoplay`, preload="metadata", captions track without `default` (curl grep 0 and 0); figcaption text exact (curl); Playwright WebKit and Google Chrome, real click on the video, both pages: muted false, volume 1, playing after 2 s, every text track disabled, 0 showing; captions.js no-ops without track[default] (kept); ./test.sh 567 passed, press kit in step without rebuild; deploy and --check in step. Commit 5d23b3e.
- Changelog: none, website only

### B-063 Put the voiced dark-mode demo film on the website  `P2`
- Added: 2026-12-23 · source: Studio orchestrator 261223-steady-tulip: Steff approved the voiced film (English voice-over) for agentshade.coachsteff.live; mirrors Dayshade B-070.
- Done when: #demo and the press page play the 43 s voiced film muted by default with controls, playsinline, preload metadata and the new poster; English captions on by default in Chrome and Safari (WebVTT track, captions.js, SRT beside it); the section text no longer says "no sound"; the press kit zip carries the new video; loop and README GIF untouched; no private text readable in the film; deployed and --check passes.
- Notes: a first version (13:35) showed Steff's real Craft Agents sessions in its opening shot; it was taken down after ~15 min and removed from main's history by force-push with Steff's OK (GitHub still serves the old SHAs by direct link; Steff decided on 23 Dec 2026, 14:25, not to file a support request, as no real secrets were exposed). The published film (sha1 a58455dc) blurs her name, client, session titles, backlog items and project names; privacy pass at 0.5 to 6.5 s, full resolution, before deploy. The pre-rewrite backup mirror was deleted on Steff's instruction (23 Dec 2026).
- Done: 2026-12-23 · evidence: hand-back to 261223-steady-tulip (curl, ffprobe of the live mp4, headless Chrome and Playwright WebKit at 1440 and 390 px light and dark).
- Changelog: none, website only

### B-064 Give the website's Minimum requirements block Dayshade's new layout  `P2`
- Added: 2026-12-23 · source: Steff, 13:31 via orchestrator 261223-zesty-frost (website-only grant of 11:12); mirrors Dayshade's requirements layout by lead 261223-lean-cloud
- Done when: (1) #requirements is its own full-width row below the Download/Then pair, its h3 styled like "Download" and "Then"; (2) items as a responsive grid (3 columns desktop, 2 tablet, 1 below ~600 px), each a bold label plus one plain line: macOS, Chip, Disk space, Needs (links the harness list), Permissions, Internet, texts as given by the orchestrator and true to the code; (3) class names and spacing identical to Dayshade's approved commit; (4) no overflow at 1440, 768, 600, 390, 320 px, light and dark, screenshots at 1440 light and 390 dark approved by the orchestrator; (5) ./test.sh passes, deployed after the orchestrator's OK, deploy --check passes.
- Notes: B-063 is the voiced demo film on the website (branch b063-redo).
- Started: 2026-12-23
- Sprint: 261223-bold-nova · worker: lead (small website change) · attempt: 1 · model: claude-opus-5-5 · branch b064
- Done: 2026-12-23 · evidence (lead): #requirements live on https://agentshade.coachsteff.live/ as Dayshade's spec sheet (665b337): one card, dl.reqs, 160 px label column, hairlines, label above value below 600 px; CSS identical to Dayshade's except the h3 at Agentshade's own heading size (orchestrator approved 13:35); six rows with About 3.4 MB (app measured 3.4 MB), README aligned; ./test.sh 567 passed; no overflow at 1440, 768, 600, 390, 320 px light and dark; screenshots 1440 light and 390 dark approved; deploy and --check in step. Commit 624d119.
- Changelog: none, website only

### B-060 Re-film the demo in dark mode, clean takes for the voiced film  `P2`
- Added: 2026-12-23 · source: Steff via Studio orchestrator 261223-steady-tulip (brief "AgentShade and Dayshade demos, version 2"): dark mode, no caption boxes, the Studio adds voice, overlays and subtitles.
- Done when: scenes a, b and c re-recorded from the current public release in a fresh Tart clone with macOS in dark mode (Settings window dark); takes without titles, end card or zooms; dark mode and the clean cut are switches in tools/demo-video so the light film can still be rebuilt; takes, logs, clean draft, cut points and a 1 fps contact sheet handed to the Studio. Website not changed until the Studio delivers the voiced film.
- Done: 2026-12-23 · evidence: v1.9.2 (public, notarized, Gatekeeper accepted) in a fresh macOS 15.7.7 clone with random MAC and ownership token, under /tmp/tart-vm.lock; takes A1 (Retina, Settings › Agents dark), B1 (Retina, 59 s, shade at 16.25 s, all done), C1 (1x, clock set to B1's start; session and core panels complete at full size). `edit.py --clean` draft 40.54 s, 1920x1080, 60 fps; every frame of its 1 fps sheet viewed: dark Settings, demo agents and made-up vault only, no dialogs. New: `APPEARANCE=dark` in record.sh/guest-config.sh, `--clean` and `<out>.cuts.json` in edit.py. Clone deleted, lock released. Delivered to the Studio session's data/takes/agentshade. Setup note: the first open of the app asks for notification permission (Don't Allow chosen before recording).
- Next: when the Studio sends the voiced mp4 and srt, replace website/media/agentshade-demo.mp4 (muted by default, controls on), keep poster and loop, deploy and --check (grant 2026-12-23).

### B-035 Write the launch FAQ on the website and in the README  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22); mirrors Dayshade B-058
- Done when: (1) a FAQ answers: why no code contributions (feedback goes to CoachSteff/feedback), why only the macOS version is open source, what Agentshade reads on the Mac and what it sends over the network (nothing unless the update check is on), what it costs in CPU and battery, how it was built, and points privacy questions to docs/ARCHITECTURE.md; (2) the CPU figure is measured on the release build (method and number recorded in the item) and the test count recounted from `./test.sh`; (3) the text goes through the CoachSteff.live Studio.
- Notes: Windows: planned, no dates or requirements; never state any.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Sharpened: 2026-12-23 · by: 261223-bold-nova (kickoff via orchestrator 261223-zesty-frost, Steff 11:12) · replaces the Done when above, the README FAQ and the "only macOS is open source" question are dropped (B-055):
- Done when: (1) website/index.html has a "Questions and answers" section `id="faq"`, like Dayshade's, with only first-time visitor questions: why contributions are not accepted (feedback via the GitHub forms bug-report-agentshade.yml and idea-agentshade.yml), what it costs in CPU and battery, what it sends over the network, what it reads on the Mac, how it was built (pointing to #how-it-was-built), and where privacy details live (docs/privacy.md); (2) the full FAQ in docs/faq.md, linked from docs/README.md and from the README's Documentation list; no FAQ section in the README; (3) every answer checked against the code with file:line in the hand-back, in particular: update check and call check (`quietCalls`) both off by default since 1.9.2, and every network call the app can make; (4) the CPU figure measured on the v1.9.2 release build (method, Mac, duration and number recorded in this item), never estimated; (5) no question or sentence about which version is open source or about Windows (beyond the existing coming-soon button), never "No account needed"; licence stated only as GPL-3.0-or-later; (6) passes the launch-text route as in B-034; (7) no em dashes, no emoji.
- Started: 2026-12-23
- Sprint: 261223-bold-nova · worker: 261223-ruby-sparrow · attempt: 1 · model: claude-sonnet-5-6 · branch b035
- Done: 2026-12-23 · evidence (lead): #faq live above #how-it-was-built on https://agentshade.coachsteff.live/ (6 questions); docs/faq.md linked from docs/README.md and README's Documentation list, no FAQ section in README; answers checked by the worker with file:line (only URLSession UpdateCheck.swift:110-135, automatic check off Settings.swift:217, call check and calendar opt-in Settings.swift:171); CPU: shade down 0.46% and 0.43% of one core on v1.9.2 (M2 Max, two displays, 120 s process CPU time); the single shade-up run (~86% at load ~50) was not published, follow-up B-062; no open-source-version or Windows sentence (live grep); voice_check PASS site and docs, gate 84/86 0 high; orchestrator text pass approved 12:21 with one change applied. Merge 133aa70, final cd3921e.
- Changelog: none, website and docs only

### B-034 Add a "How it was built" section to the website  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22); mirrors Dayshade B-056
- Done when: (1) the site tells the full story of how Agentshade was built: AI coding agents, backlog and sprints (links to BACKLOG.md, CHANGELOG.md, docs/ARCHITECTURE.md), the release history, the recounted test count, Developer ID signing and notarization, no telemetry, and that the content, the launch campaign and the social media planning are made with AI in the CoachSteff.live Studio, with a link to it; (2) every number in it checked against the repo on the day of publishing; (3) the text goes through the CoachSteff.live Studio.
- Notes: Steff (2026-12-22): tell it fully, with agents and real numbers. Base it on the repo history and LeftBrain.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Sharpened: 2026-12-23 · by: 261223-bold-nova (kickoff via orchestrator 261223-zesty-frost, Steff 11:12) · replaces the Done when above:
- Done when: (1) website/index.html has a section `id="how-it-was-built"` titled "How it was built", placed and styled like Dayshade's (website/index.html of Dayshade, same subheadings: the start, release by release, AI coding agents backlog and sprints, checks before it reaches you, content and launch), linked from the FAQ's "How was it built?" answer; (2) public line only: built with AI coding agents from a written backlog; content and the launch campaign made with AI in the CoachSteff.live Studio, with a link to it; never that launch conversations, replies or feedback are handled by AI agents; (3) every number (commits, co-authored commits, backlog item count, versions in CHANGELOG.md, GitHub releases, test count from `./test.sh`, signing since which version) recounted on 23 Dec 2026 with the command recorded in the hand-back; (4) passes the launch-text route: steff-writer voice_check.py clean, then the brand-voice and quality-control skills, then the orchestrator's pass before deploy; (5) no em dashes, no emoji, English, short paragraphs.
- Started: 2026-12-23
- Sprint: 261223-bold-nova · worker: 261223-prime-halo · attempt: 1 · model: claude-sonnet-5-6 · branch b034
- Done: 2026-12-23 · evidence (lead): #how-it-was-built live (the start, release by release, agents backlog and sprints, checks, content and launch); claims checked against the first commit a75aade and CHANGELOG (1.4.0 download, 1.6.0 Homebrew and shortcuts, 1.9.0 four harnesses); counts made evergreen at the orchestrator's request (every version, most commits co-authored, more than 550 checks: ./test.sh 567); privacy line "The only request the app sends by itself..." aligned in docs/privacy.md, README and docs index; voice_check PASS, gate 100; orchestrator approved 11:53. Merge dc74d7f, 3555059.
- Changelog: none, website and docs only

### B-036 Build a press kit page for Agentshade  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22); mirrors Dayshade B-059
- Done when: (1) `website/press/` (linked from the footer) offers the app icon (1024 px PNG), five screenshots made with demo agents and a made-up vault, the demo video, one paragraph about Agentshade, the facts line (version, macOS 15 or newer on Apple silicon, free, site, download, uninstall via Trash or `brew uninstall --cask agentshade`), Steff's photo and bio; (2) a single zip of all of it; (3) bio and photo taken from coachsteff.live and the text goes through the CoachSteff.live Studio; (4) live after `tools/deploy-website.sh`.
- Notes: after B-033.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Sharpened: 2026-12-23 · by: 261223-bold-nova (kickoff via orchestrator 261223-zesty-frost, Steff 11:12) · replaces the Done when above; no photo or bio of Steff in this repo:
- Done when: (1) website/press/index.html, following Dayshade's website/press/, offers the app icon (1024 px PNG), five screenshots made with made-up agents and a made-up vault (`--render`/`--explore` with `--vault /private/tmp/...`, never Steff's sessions, vault or settings), the existing demo video and GIF by their current paths (not re-recorded, not renamed: the Creator agent is making new recordings that drop in later), one paragraph about Agentshade, and a facts line (version, requirements as in #requirements, free, GPL-3.0-or-later, site, download, uninstall) whose version is generated and checked like the badges; (2) "Photo and full bio" links to https://coachsteff.live/en/press and contact to https://coachsteff.live/en/contact, no photo, town or personal bio in the repo; (3) one zip built by tools/press-kit.sh from the page, deterministic, and `tools/press-kit.sh --check` run by ./test.sh fails when zip or version is stale; (4) a "Press kit" link in the footer; (5) the page's texts pass the launch-text route as in B-034; (6) live at https://agentshade.coachsteff.live/press/ after deploy, URL reported to the orchestrator.
- Started: 2026-12-23
- Sprint: 261223-bold-nova · worker: 261223-neat-fern · attempt: 1 · model: claude-opus-5-6 · branch b036
- Done: 2026-12-23 · evidence (lead): https://agentshade.coachsteff.live/press/ 200, zip 200 (20.4 MB, 8 files), icon 1024 px, five made-up screenshots (lead viewed 1, 3, 4, 5: sample agents and made-up folders only), existing demo video by its path, generated facts line (version 1.9.2, Code: GPL-3.0-or-later), photo/bio and contact link to coachsteff.live, same brand bar as the home page, "Using the pictures" with Steff's line (11:52) linking TRADEMARKS.md, footer Press kit link; tools/press-kit.sh deterministic (same sha256 twice), --check run by ./test.sh and fails on stale zip or version; voice_check PASS, gate 97; orchestrator approved. Merge b5ed1bc, 5bc7978.
- Viewports (lead, merged pages, headless Chrome CDP): home and press at 1440, 768, 600, 390, 320 px, light and dark, scrollWidth = innerWidth in 20 of 20; deploy --check in step.
- Changelog: none, website only

### B-061 Align Agentshade's website and docs structure with Dayshade's  `P2`
- Added: 2026-12-23 · source: Steff, 11:12 via orchestrator 261223-zesty-frost: "let a lead add those sections to Agentshade's website and docs today, with no new app version"
- Done when: (1) a written comparison (in the hand-back and docs/launch/site-structure.md) of Agentshade's and Dayshade's live sites and docs on: brand-bar buttons (Documentation, Report a bug, Suggest an idea), Open source section and footer links, "Listed on" row, scroll-padding, requirements block, privacy section, badges and pills, FAQ, How it was built, press kit, docs index; (2) every difference that is website or docs only fixed on the Agentshade side, or recorded with the reason it stays (e.g. no "Listed on" row until a listing is live, B-059); (3) differences that should change on Dayshade listed for the orchestrator, Dayshade not edited; (4) checked at 1440, 768, 600, 390 and 320 px, light and dark, no horizontal overflow; (5) ./test.sh passes.
- Started: 2026-12-23
- Sprint: 261223-bold-nova · worker: 261223-warm-salmon · attempt: 1 · model: claude-sonnet-5-6 · branch b060 (named before the renumbering)
- Notes: renumbered from B-060 on 2026-12-23 at the orchestrator's request; B-060 is left free for the owner of branch b060-demo-dark (dark demo video).
- Done: 2026-12-23 · evidence (lead): docs/launch/site-structure.md compares 28 aspects; fixed here: the which-version-is-open-source wording in meta, og, twitter (tagline), Open source section, build note, footer, pill and badge (tools/badges.swift: code, educational example), demo video fallback link, Copy button labels, maker button at 320 px; Dayshade differences reported to the orchestrator. Merge 8c3bbc8.
- Changelog: none, website and docs only

### B-058 Let website anchor links land below the sticky top bar  `P3`
- Added: 2026-12-23 · source: lead 261222-jade-bamboo, seen while checking B-057; orchestrator 261222-airy-grove decided (08:03).
- Done when: links to #requirements, #install, #demo and the other anchors put their target below the 73 px brand bar at 1440 and 390 px; deployed, --check passes.
- Done: 2026-12-23 · evidence: `html { scroll-padding-top: 88px; }` in website/style.css. Every visible id on the page measured at 1440 and 390 px, light and dark: target top at 88 px, bar bottom at 73 px (maker-title sits lower because the page ends). Pictures in lead session data/b058. Deployed, --check passes.

### B-057 List the minimum requirements in the README and on the website  `P1`
- Added: 2026-12-23 · source: Steff, 08:00 via orchestrator 261222-airy-grove: "we need of course to list minimal specs." Follows the App Docs skill, section 1 item 6.
- Done when: README "Minimum requirements" lists macOS, chip, disk space, a supported agent app, permissions and internet use, each from the build or measured; the website Install section shows the same list at 1440/390 light and dark; deployed, --check, live HTML checked; ./test.sh passes, links resolve.
- Done: 2026-12-23 · evidence: values from the v1.9.2 release: LSMinimumSystemVersion 15.0 and build.sh `-target arm64-apple-macos15`, `lipo -archs` arm64 only; installed app 4.0 MB (`du -sk` 4084 KB on the app in Agentshade-1.9.2.dmg), stated as 5 MB; Info.plist usage descriptions only for calendars, entitlement only personal-information.calendars; notifications requested at launch when notifications are on (the default, App.swift:98); the call check reads only whether a device is in use, no permission. Memory and CPU not stated (not measured). README section renamed (docs/building.md anchor updated), website list under Download with id `requirements`, the Install lead no longer repeats macOS and chip. 92 relative links, 0 broken; ./test.sh passes; 1440/390 light and dark, 0 px overflow, pictures in lead session data/b057. Deployed, --check passes.

### B-056 Add a "Documentation" button to the website's top bar  `P1`
- Added: 2026-12-23 · source: Steff, 07:52 via orchestrator 261222-airy-grove: "I would like you to add a 'Documentation' button in the top bar".
- Done when: the brand bar has a Documentation button styled like Report a bug / Suggest an idea, linking to https://github.com/CoachSteff/agentshade/tree/main/docs; logo and three buttons fit at 1440 and 390 px, light and dark; deployed, --check passes, live HTML has the link in the brand bar.
- Done: 2026-12-23 · evidence: Documentation first, then Report a bug, Suggest an idea. Below 600 px the buttons show short labels (Docs, Bug, Idea; the full label stays for screen readers) so they stay on one line: measured at 1440, 768, 600, 599, 561, 390, 360 and 320 px, light and dark, one row, bar 73 px, 0 px overflow (at 561 px the full labels wrapped, hence the 599 px breakpoint). Pictures in lead session data/b056. Deployed, --check passes.
- Steff, 23 Dec 2026 07:55 via orchestrator: fine with the short phone labels Docs, Bug and Idea.

### B-054 Make the call check (microphone or camera in use) off by default  `P1`
- Grant: Steff, 23 Dec 2026 07:41 via orchestrator: "yes", publish v1.9.2 the same way as v1.9.1 once B-054 is reviewed and merged; release notes and CHANGELOG say plainly the microphone and camera check is now off by default and anyone who had it on can turn it back on once in Settings.
- Added: 2026-12-23 · source: Steff, 07:36 via orchestrator 261222-airy-grove: "Should the microphone and camera check stay on by default?" "No".
- Done when: `quietCalls` is off for new installs and for users who never chose it, while a user who explicitly turned it on keeps it on; Settings shows it off; README, docs/privacy.md, docs/settings.md and the website say it runs only if you turn it on; a unit test covers the default and the stored-settings cases; ./test.sh passes; checked live with a test bundle id and its own defaults (never Steff's domain); CHANGELOG under 1.9.2. v1.9.2 prepared on a release branch, notarized and stapled, not published until Steff's grant.
- Notes: `save()` writes the whole struct, so every user who ever saved a setting has `quietCalls: true` stored without having chosen it; the worker needs a marker that records an explicit choice.
- Sprint: lead 261222-jade-bamboo · worker: 261223-keen-clay · attempt: 1 · model: claude-opus-5-6 · branch b054
- Done: 2026-12-23 · evidence: e30980f + 92c567f (worker 261223-keen-clay). `quietCalls` defaults to false; its didSet stores `quietCallsChosen`; decoded(from:) turns a stored quietCalls without that record off (old default, not a wish). Limit: before 1.9.2 a deliberate on cannot be told from the default, so those users turn it on once. 567 tests (Tests/QuietCallsTests.swift). Live check with bundle id ...b054test: fresh off, old-style stored true off, chosen on stays on, real switch on/off/on survives a relaunch; test domain removed, Steff's settings unchanged. README, docs/privacy.md, docs/settings.md, ARCHITECTURE and website say it runs only if you turn it on (the website card also says calendar meetings and quiet hours are opt-in). Release build from 92c567f: notarized, spctl accepted app and DMGs, stapled, version 1.9.2.
- Released: v1.9.2

### B-055 Drop "only the macOS version is open source" from the website  `P1`
- Added: 2026-12-23 · source: Steff, 07:36 via orchestrator: "a" (yes). Keep the Windows button and its "coming soon" note.
- Done when: the sentence is gone from the Open source section; 1440/390 light and dark checked; deployed; --check passes.
- Sprint: lead 261222-jade-bamboo (website only)
- Done: 2026-12-23 · evidence: the paragraph "Only the macOS version is open source. The coming Windows version is a separate app, and its code will not be published." removed from website Open source; Windows button, its "coming soon" note and the Download section's "A Windows version is coming soon." kept (they make no open-source claim). 1440/390 light and dark, 0 px overflow, pictures in lead session data/b055/shots. Deployed, --check passes.
- Released: v1.9.2

### B-052 Publish v1.9.1  `P1`
- Grant: Steff, 23 Dec 2026 07:06 via orchestrator: "yes", the same route as v1.9.0; publish only after B-053 is merged into release-1.9.1, and rebuild notarized if needed.
- Added: 2026-12-23 · source: orchestrator 261222-airy-grove (23:54): prepare v1.9.1 with B-047 to B-051, publish only after Steff's grant.
- Prepared: branch `release-1.9.1` (pushed, commit 08c4ea7 on main bef8b85): build.sh 1.9.1, CHANGELOG `## [1.9.1] - Unreleased`, badges. `./build.sh release` on 2026-12-23 00:58: notarized and stapled; spctl "accepted, source=Notarized Developer ID" on the app and the DMG, stapler validate passes on both, CFBundleShortVersionString 1.9.1; Agentshade.dmg identical to Agentshade-1.9.1.dmg (sha256 3894c0f1a61947f9a5fd2183d99607308fffa84101756d751385733109fe911e), zip sha256 a1da01be38de4526e59ecadd7f66b7b0470968c936e05e168e5661fb1a9f1f47. Files in /Users/steffvanhaverbeke/Developer/agentshade-lead/build/ and copies in /Users/steffvanhaverbeke/.craft-agent/workspaces/developer/sessions/261222-jade-bamboo/data/v1.9.1/. Draft notes: /Users/steffvanhaverbeke/.craft-agent/workspaces/developer/sessions/261222-jade-bamboo/data/v1.9.1/notes-1.9.1.md (download line plus the 1.9.1 Fixed and Added sections).
- Done when (after Steff's yes): on release-1.9.1, CHANGELOG heading becomes `## [1.9.1] - <date>`, B-047 to B-051 get `- Released: v1.9.1`; merge into main, push; `git tag -a v1.9.1 -m v1.9.1` and push; `gh release create v1.9.1 --title v1.9.1 --notes-file <notes> --latest Agentshade.dmg Agentshade-1.9.1.dmg Agentshade-1.9.1.zip` (the prepared files; rebuild only if main changed); download through releases/latest matches the sha256 and passes spctl and stapler; cask bumped by hand in ~/Developer/homebrew-tap after `git log origin/main..` is empty, `tools/update-cask.sh --check` in step; `tools/deploy-website.sh` then `--check`.
- Done: 2026-12-23 · evidence: B-053 merged into release-1.9.1 (52749cb), so build.sh changed and the release was rebuilt: `./build.sh release` with .release.env, notarized and stapled, spctl accepted the app and DMG (Notarized Developer ID), version 1.9.1; Agentshade.dmg = Agentshade-1.9.1.dmg sha256 981dbe5255f7b2c206466ae824751160e96a624fb933d869898e433dc546ac12, zip b38ac2cc5fd969aeb359762aaaa46b39b7382944f95cdcddbf6e6fb959f4d221. Release commit 55e56c0 (main fast-forwarded), tag v1.9.1, GitHub release with the 3 files (latest); download via releases/latest has the same sha256, spctl accepted, stapler valid. Tap: no foreign commits, cask hand-bumped 47614ea, update-cask.sh --check in step, brew info 1.9.1. Website deployed, --check shows v1.9.1; live page has the Documentation links and the corrected privacy line. GitHub README render shows the new README.
- Released: v1.9.1

### B-053 Make the README short and readable, move technical docs to docs/, remove private signing details  `P1`
- Added: 2026-12-23 · source: Steff, 07:03, via orchestrator 261222-airy-grove: the GitHub page shows private details (Developer ID, signing), the Privacy section is an unreadable block, the Windows open-source line is repeated and may change; keep README easy for people deciding to use, explore or build, with deeper docs in docs/, linked from the website.
- Done when: (1) README.md is short: tagline, demo GIF/video, screenshots, what it does, requirements, install (DMG, Homebrew), a basic manual (using it, main Settings in a few lines), privacy in at most about five short plain bullets, the two per-app feedback links, licence in one or two lines, author, and a Documentation list linking docs/; every fact stated once. (2) Technical material moves to specific docs/ files (docs/README.md index, settings.md, where-it-looks.md, privacy.md rewritten readably with headings, command-line.md, building.md, plus ARCHITECTURE.md and shortcut-clash.md in the index); nothing useful lost, checked by diffing the old README against the new files. (3) No private signing details in any tracked file at HEAD (a `git grep` for the Team ID, the signing identity name and the notary profile name returns nothing); build.sh release reads AGENTSHADE_SIGN_IDENTITY / AGENTSHADE_NOTARY_PROFILE or a git-ignored .release.env and fails clearly without them; .release.env exists on this Mac so `./build.sh release` still works (proved without publishing); public docs say generically that release builds are signed and notarized with a Developer ID you supply; history not rewritten. (4) No mention of a Windows version in README.md, docs/ or CONTRIBUTING (badge alt text and licence section included); the licence line says only that this repository's code is GPL-3.0-or-later; the website may keep its Windows button. (5) The website links Documentation (https://github.com/CoachSteff/agentshade/tree/main/docs) in Open source and the footer; checked at 1440 and 390 px, light and dark; deployed; `tools/deploy-website.sh --check` passes. (6) `./test.sh` passes, relative links in README and docs/ resolve, the GitHub render of README checked. (7) The same changes on branch release-1.9.1, and its notarized build still matches or is redone, not published.
- Notes: the decision "only the macOS version is open source" stands but is no longer stated in the repo. The Team ID stays visible in signed apps via codesign (orchestrator tells Steff).
- Sprint: lead 261222-jade-bamboo · worker: 261223-quiet-topaz · attempt: 1 · model: claude-opus-5-6 · branch b053 
- Evidence: 2026-12-23, b053 46895ea + merge 05250ac (worker 261223-quiet-topaz; hand-back with section map in that session's data/handback.md). README 256 -> 137 lines; docs/README.md, settings.md, where-it-looks.md, privacy.md, command-line.md, building.md. ./test.sh 554 passed, badges in step; 91 relative links in README and docs/, 0 broken; GitHub markdown API render of README and every docs page looked at, no broken images; website Documentation link in Open source and footer, 1440/390 light/dark, 0 px overflow; the private-details grep returns nothing at HEAD. build.sh release reads AGENTSHADE_SIGN_IDENTITY / AGENTSHADE_NOTARY_PROFILE from the environment or the git-ignored .release.env, and stops with a clear message when missing (tested); a real `./build.sh release` with .release.env was notarized, spctl accepted the app and DMG. Lead review: also corrected the website privacy line (the microphone and camera check is on by default, as the code and docs say) and the last identity wording in BACKLOG.
- How-to for the other apps (orchestrator, 07:06): (1) move signing values out of build scripts: read `<APP>_SIGN_IDENTITY` and `<APP>_NOTARY_PROFILE` from the environment, else source a git-ignored `.release.env` in the repo root, and exit 1 with a message naming the missing variables; add `.release.env` to .gitignore and create it on each release Mac. (2) Public docs say only that release builds are signed and notarized with a Developer ID you supply. (3) Check with `git grep -nI` for the Team ID, the identity name and the notary profile name; it must return nothing at HEAD (history is not rewritten). (4) README keeps tagline, demo, pictures, big picture, requirements, install, basic use, five privacy bullets, feedback, licence, author, and a Documentation list; settings, file locations, full privacy, command line and building go to docs/ with docs/README.md as index; the website links docs/ in the open source section and footer. (5) No mention of other-platform versions in repo docs or badge alt text.
- Released: v1.9.1

### B-051 Make cut, copy, paste and select all work in Settings text fields  `P2`
- Added: 2026-12-23 · source: B-050 worker 261222-refined-eclipse: Agentshade has no Edit menu (menu bar app), so ⌘C, ⌘V, ⌘X and ⌘A probably do nothing in Settings text fields, such as the name of your own harness (B-026), the vault path or the font name. Not tested yet.
- Done when: in Settings, the custom harness name field and one other text field accept ⌘V (pasting a known string), ⌘C and ⌘X (pbpaste shows the text) and ⌘A, checked live 3 of 3 on this Mac with a test copy (own bundle id), saving and restoring the clipboard first; ⌘Q and ⌘W keep working; the overlay's key-leak protection (B-048) and ⌘C (B-050) unchanged; `./test.sh` passes.
- Sprint: lead 261222-jade-bamboo · worker: 261222-wild-crow · attempt: 1 · model: claude-opus-5-6 · branch b051 · for an unpublished v1.9.1
- Done: 2026-12-23 · evidence: bug confirmed first: ⌘V, ⌘A, ⌘C, ⌘X, ⌘Z did nothing in the harness name field, and ⌘W and ⌘Q did nothing in Settings either. Fix: a standard, never shown main menu (Sources/MainMenu.swift: Quit, Close Window, Undo, Redo, Cut, Copy, Paste, Select All, no targets) set at launch (Sources/App.swift:56); it ignores every key while the overlay has the keys; lead read the diff. Worker's live check on this Mac, test copy, real key events, 3/3 each: ⌘V, ⌘A, ⌘C, ⌘X in the harness name field (plus ⌘Z, ⇧⌘Z) and in the folder panel's Go to folder field; ⌘W closes Settings, ⌘Q quits; on the shade over a probe app, also with Settings open behind, a, s, ⌘V, ⌘X, ⌘A, ⌘Z, ⌘W, ⌘Q sent 0 keys to the front app and changed nothing, ⌘C still copied (B-050). Clipboard saved at 00:49:46 (already empty text) and restored identical after every run. Tests/MainMenuTests.swift; `./test.sh` passed on merged main. Commit f44b5fb. Not tested on macOS 15.
- On macOS 15 (2026-12-23, same VM, build of main 651dc32, 2/2 each): ⌘V and ⌘A in the Add Harness name field; ⌘W closes Settings, the app keeps running; on the shade over TextEdit ⌘V, ⌘Q and a letter changed nothing and both apps kept running; ⌘C in a session panel copied (B-050). Not tried there: ⌘X, ⌘Z and ⌘Q in Settings.
- Released: v1.9.1

### B-050 Make ⌘C copy selected text in an Explore panel  `P3`
- Added: 2026-12-23 · source: B-047 worker 261222-refined-eclipse: in a macOS 15 VM, ⌘C does not copy text selected in an Explore panel (before and after B-047, one try each), although Sources/App.swift says "⌘C still copies"; right-click Copy works; ⌘C works in TextEdit in the same VM.
- Done when: on macOS 15 and on this Mac, text selected in a session panel is on the clipboard after ⌘C (pbpaste shows it, 3 of 3 each); other key presses still go nowhere; `./test.sh` passes.
- Sprint: lead 261222-jade-bamboo · worker: 261222-refined-eclipse · attempt: 1 · model: claude-opus-5-6 · branch b050 · for an unpublished v1.9.1
- Done: 2026-12-23 · evidence: cause: a menu bar app has no Edit menu, so nothing turned ⌘C into copy: (not B-048: it also failed before). Fix: OverlayWindow.performKeyEquivalent handles ⌘C alone (Caps Lock allowed) and sends copy: to the first responder; the empty keyDown that stops key leaks is unchanged (Sources/App.swift:17); lead read the diff. macOS 15.7.7 VM at Retina, TextEdit in front, shade by idle timer: pbpaste gave the selected word 3/3; letters, ⌘V, ⌘X, ⌘A, Backspace left TextEdit unchanged 3/3; Tab, arrow, Return and Esc behave 3/3. This Mac (macOS 27): 3/3 with the fix, 0/3 without, in a test program around the real overlay window. Tests/OverlayWindowTests.swift (stand-in, never the clipboard); `./test.sh` passed on merged main. Commits 3d1d612, 01c5b2d. Incident: the first live check on this Mac (about 00:41) wrote to the clipboard and could not save what was there (read 0 items), so anything Steff had copied may be gone.
- Released: v1.9.1

### B-049 Keep the shade at full frame rate while the Settings window exists  `P3`
- Added: 2026-12-22 · source: B-033 worker 261222-refined-eclipse, seen while recording the demo: while the Settings window exists, also after it was closed, the shade runs at about 20 fps instead of 30 to 50 fps in the same VM; the Settings preview seems to keep drawing.
- Done when: the Settings preview stops drawing when the window is closed or hidden behind the shade; a measured frame rate of the shade with and without a closed Settings window (same machine, method recorded) differs by less than 10%; `./test.sh` passes.
- Sprint: lead 261222-jade-bamboo · worker: 261222-wild-crow (after B-048) · attempt: 1 · model: claude-opus-5-6 · branch b048 · for an unpublished v1.9.1
- Done: 2026-12-23 · evidence: cause: the Settings preview is a 20 fps TimelineView that kept drawing in a closed, miniaturised or covered window until quit (about 25% of a core with no shade up). Fix: the app pauses it from the window's occlusion state and the displays the shade covers (Sources/App.swift:421, rule SettingsPreview.runs in Sources/SettingsNavigation.swift, used in SettingsView.swift:76); lead read the diff. Worker's measurements on this Mac (temporary draw counter in SceneRenderer.draw, 5 s windows, same script for both builds): preview 20 fps visible, about 0.5 fps redraws when closed, miniaturised, covered or behind the shade; CPU with Settings closed 27% before, 0% after; shade at the 60 fps setting, never-opened vs opened-then-closed Settings: before 50 vs 42 fps (15% lower), after 48 vs 51 fps (no loss); preview still animates when visible, after restore and reopen. 5 new checks in Tests/SettingsNavigationTests.swift; `./test.sh` passed on merged main. Commits bf499ed, e2f8195. Not tested on macOS 15.
- On macOS 15 (2026-12-23, worker 261222-refined-eclipse, fresh Tart VM 15.7.7 Retina, temporary draw counter, 60 fps setting): shade with Settings never opened 33/28 fps, opened then closed 29/29 fps (without B-049: 17), open behind the shade 36/30 fps (without: 18/17); the preview drops to about 0.5 draws/s when closed or behind the shade, and is back at 20 fps when reopened 2/2. Run-to-run spread is several fps, so it shows the large loss gone rather than proving under 10%.
- Released: v1.9.1

### B-047 Draw every row of the first Explore panel completely  `P2`
- Added: 2026-12-22 · source: B-033 worker 261222-refined-eclipse, seen while recording the demo: the first panel opened after the shade appears misses text: a session panel without its "Model" label, or a core panel without the value of its "Models" row (seen 3 of 3 and 1 of 1 in v1.8.0 on macOS 15.7.7, Tart, Retina); the second panel is complete. Suspect `.textSelection(.enabled)` on DetailPanel with the opening transition.
- Done when: on macOS 15 (Tart VM) and on this Mac, the first panel opened after the shade appears, for a session, a harness and the core, shows every label and value (screenshots of each, light of the default theme); a reproduction recipe is in the item; `./test.sh` passes.
- Sprint: lead 261222-jade-bamboo · worker: 261222-refined-eclipse · attempt: 1 · model: claude-opus-5-6 · branch b047 · for an unpublished v1.9.1 (orchestrator 261222-airy-grove, 23:54)
- Reproduction: macOS 15.7.7 in a Tart VM at 1440x810 points, 2x, default theme, five demo agents: start, let the shade appear, click a session or the core. Without the fix: session panel 10/10 openings with an empty text (always the Input amount, often the Model label), core 5/5 (Models value), harness 0/5; none at 1x.
- Done: 2026-12-23 · evidence: cause `.shadow` on DetailPanel over texts that were not flattened into one layer (shadow off: all texts drawn; text selection, transition and material ruled out one by one). Fix: `.compositingGroup()` before the panel's backgrounds (Sources/Explore.swift:140); text selection kept (double-click selects, right-click Copy works). After the fix on macOS 15 at Retina, merged build: first panel complete for session 10/10, harness 3/3, core 3/3; lead viewed /Users/steffvanhaverbeke/.craft-agent/workspaces/developer/sessions/261222-refined-eclipse/data/b047/shots/m.png (16 first panels, every label and value present). At 1x on this Mac `--explore` renders before and after match (max 7/255 per channel inside the panel). `./test.sh` passed on merged main. Commits 2670112, b9acf16. Tested in a VM, not on a physical Retina Mac.
- Released: v1.9.1

### B-048 Open what you click on the first click after the shade appears by itself  `P2`
- Added: 2026-12-22 · source: B-033 worker 261222-refined-eclipse, seen while recording the demo: after idle, the first click on a node only highlights it and opens nothing (seen once in v1.8.0, Tart); after a click on empty space, or when Agentshade was already in front, clicks work. Probably the overlay window does not accept the first mouse click.
- Done when: with another app in front and the shade shown by the idle timer, one click on a session opens its panel (live check in a Tart VM, 5 of 5); keyboard behaviour unchanged; `./test.sh` passes.
- Sprint: lead 261222-jade-bamboo · worker: 261222-wild-crow · attempt: 1 · model: claude-opus-5-6 · branch b048 · for an unpublished v1.9.1
- Done: 2026-12-23 · evidence: cause: showOverlay's NSApp.activate() is refused by macOS when the shade comes up by itself, so the first click only brought Agentshade forward, and every key typed went to the app behind (Tab, a, s, Return, Esc reached it; Esc did not close the shade). Fix: OverlayWindow is a non-activating NSPanel that takes keys, its hosting view accepts the first mouse (Sources/App.swift:8, :20), and closing always gives the front back to the previous app (:366). Lead read the diff. Worker's live check on macOS 27, test copy with its own bundle id, real idle timer, probe app in front: first click opens the session panel 5/5 on the main and 5/5 on the second display (before 0/3, 0/1); keys stay on the shade, 0 leaked; Esc and Return to work behave; the front app gets keys back. Tests/OverlayWindowTests.swift; `./test.sh` passed on merged main. Commits d2e6d0e, 6f0f0d1. Not yet checked on macOS 15 or with an app in full screen.
- On macOS 15 (2026-12-23, worker 261222-refined-eclipse, Tart VM, merged build, TextEdit in front, shade shown by the idle timer): first click on a session opened its panel 6/6; typed letters never reached TextEdit 6/6; Esc closed the panel, a second Esc the shade, and TextEdit took the next letter 6/6.
- Released: v1.9.1

### B-033 Make a 30–45 s demo video and a 10 s GIF of Agentshade  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22); mirrors Dayshade B-055
- Done when: (1) an MP4 (H.264, 1080p or more, 30–45 s, no voice, text on screen) recorded from the real app shows agents starting, the shade appearing, Explore, and agents finishing; (2) a 10 s GIF or looping WebM under 5 MB for README and social; (3) both use demo agents and a made-up vault, never Steff's own sessions or settings; (4) README shows the GIF near the top and the website links or embeds the video without third-party scripts.
- Notes: needed for Product Hunt (2027-01-02), the press kit (B-036) and the posts. Live recording needs Steff's installed copy quit and /tmp/agentshade-app.lock.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Sprint: lead 261222-jade-bamboo · worker: 261222-refined-eclipse · attempt: 1 · model: claude-opus-5-6 · branch b033 · phase 1 (prepare, dry run on v1.8.0) now, recording after v1.9.0 is public
- Done: 2026-12-22 · evidence: lead's ffprobe: `website/media/agentshade-demo.mp4` h264, yuv420p, 1920x1080, 60 fps, 40.8 s, no audio, moov before mdat, 16.5 MB, poster `agentshade-demo-poster.jpg`; `website/media/agentshade-loop.mp4` 10.0 s, 3.4 MB; `docs/images/agentshade-demo.gif` 10.0 s, 720x406, 4.7 MB. Recorded from the public v1.9.0 (About 1.9.0) in a fresh macOS 15.7.7 Tart clone with random MAC and an ownership token checked on every SSH, demo transcripts written by tools/demo-video/demo-agents.swift and a made-up vault: agents starting, the shade, Explore with the token panel (caption "See the tokens each session has used"), core panel, agents finishing, end card; nothing sped up. Lead viewed a contact sheet of one frame per second and a full-size panel frame: only demo agents and the made-up vault, panel labels complete. Workaround: B-047 (blank text in the first Explore panel at Retina) reproduces in v1.9.0, so the Explore take ran at 1x display scale. Worker checked the site at 1440 and 390 px in light and dark: no overflow, no third-party requests, video plays. VM incident (22:17-22:25, Dayshade SSH reached this clone and ran a failed ~/audit.sh) handled: script deleted, random MAC, clone deleted afterwards, base image kept. `./test.sh` 538 passed on merged main. Commit 2487ed8.

### B-026 Let users add their own harness in Settings  `P3`
- Added: 2026-12-22 · source: Steff, session 261222-sleek-lotus, split off B-023; requested again in 261220-tall-pearl
- Done when: Settings › Agents can add a named custom harness by choosing a local transcript folder and a supported log format; a matching fixture appears under that harness without duplicating a session already detected by a built-in. The entry persists across relaunch, can be edited or removed, and an unreadable folder or unsupported format is reported without adding a non-working entry. `./test.sh` passes.
- Notes: offer a symbol choice and use the known log parsers; arbitrary new formats are not in scope. Coordinate with B-023's discovery and parsers.
- Promoted: 2026-12-22 · by: 261220-tall-pearl · confirmed: 2026-12-22 (Steff, in session)
- Sprint: lead 261222-jade-bamboo · worker: 261222-coral-oak · attempt: 1 · model: claude-opus-5-6 · branch b026
- Done: 2026-12-22 · evidence: Settings › Agents card "Your own harnesses" with Add Harness… and Edit… sheets (name, 8 symbols, folder via NSOpenPanel, format Claude Code, Codex, Mistral Vibe or opencode), all SettingRow; sessions carry AnyHarness (.builtIn or .custom); Tests/CustomHarnessTests.swift: no duplicate when the folder overlaps ~/.claude/projects (folder, one project, ~/.claude, a symlink), decode default for existing users, validation (missing, unreadable, no transcripts, wrong format, same folder twice), turning off, token counts for Claude and Codex formats; lead viewed /private/tmp/b026/pics agents-light.png, sheet-edit-dark.png and ring.png (Otter on the harness ring with its own symbol); worker's live relaunch checks on a test bundle id (rename, off, remove persisted), problems shown live; the folder panel itself was not clicked through live (standard NSOpenPanel, add path covered by tests). `./test.sh` 538 passed on merged main. Commit bd8a994. Overlapping folders: the own harness takes those sessions' name; removing it gives them back.
- Released: v1.9.0

### B-023 Detect and show more harnesses and model families out of the box  `P2`
- Added: 2026-12-22 · source: Steff, session 261222-sleek-lotus: "andere modellen en harnassen toevoegen, eventueel met een detectie"; scope chosen 11:18 (option c: built-ins with detection first, user-defined later as B-026)
- Done when: Cursor, opencode, Mistral Vibe and Aider are built-in harnesses with a name, symbol and Agents-pane source line; each is detected by its own data folder on disk and offered in the Agents pane only when present; a running session in each shows in the rings with its title, activity and model (live check per harness on this Mac, or recorded transcripts where it is not installed); model names from these harnesses classify into a family (`ModelFamily.classify`), with a test per new pattern; each new parser has a fixture test in Tests/; ./test.sh passes. A harness whose sessions cannot be read locally (e.g. stored only in a database or the cloud) is recorded in Notes with why and left out, not faked.
- Done when (added 2026-12-22, Steff): Settings › Agents has a “Check for Harnesses” action that rescans known local transcript locations, shows newly detected supported harnesses without a restart, and reports when none are found; rerunning does not duplicate entries or reset enable/disable choices.
- Notes: today harnesses are a fixed enum in Sources/Agents.swift (`Harness`) and families come from `ModelFamily.classify`.
- Promoted: 2026-12-22 · by: 261222-sleek-lotus · confirmed: 2026-12-22 (Steff, in session)
- Sprint: lead 261222-jade-bamboo · worker: 261222-coral-oak · attempt: 1 · model: claude-opus-5-6 · branch b023
- Done: 2026-12-22 · evidence: Sources/MoreHarnesses.swift readers for Cursor (chat store SQLite + app transcripts), opencode (1.x files and 2.x opencode.db), Mistral Vibe (~/.vibe/logs/session) and Aider (history files in folders of running Aider processes and of other harnesses' cwd, never folders macOS guards); SQLite read only through Sources/DatabaseCopy.swift (APFS clone of db and -wal, removed after); Sources/HarnessList.swift lists the four only when their data folder exists (a bare ~/.cursor does not count); Tests/MoreHarnessesTests.swift: fixture per parser, model-family patterns, a locked database still read, Check for Harnesses finds each by folder, says "No new harnesses found.", never duplicates and keeps disabled choices; lead viewed -snapshotSettings Agents pane light and dark (/tmp/b023/agents-*.png): source lines, Check for Harnesses right-aligned; worker's live check: opencode, Vibe and Aider run against a fake local model in their own HOME, then `CFFIXED_USER_HOME=… --scan`; Cursor from fixtures only (no sign-in). Lead's `--scan` on merged main 1.6 s; `./test.sh` 478 passed on merged main. Commits 47c70cf, 17854e0. Notes: the Cursor IDE's new chats under ~/.grok/agent-host-daemon are not read.
- Released: v1.9.0
- Mistral key check (worker 261222-coral-oak, 22 Dec 23:56): the first Vibe test (22:21:36 to 22:22:08) ran with `env -i`, an isolated HOME (no login keychain reachable) and no Mistral variable; three Keychain lookups at start found nothing; Steff's keychain has no item under Vibe's service names (ai.mistral.vibe, vibe, ai.mistral.vibe.oidc), attributes checked only; Vibe logged no Mistral request or error in that run, while later runs with a dummy key logged Mistral's 401 answers; model calls went to the fake server on 127.0.0.1:8765; Steff's real ~/.vibe unchanged. Network traffic was not captured, so keyless requests to Mistral cannot be excluded, but no key was read or sent: no reason to rotate.

### B-025 Show each session's token use in Explore, as numbers and a chart  `P2`
- Added: 2026-12-22 · source: Steff, session 261222-sleek-lotus: "een grafische en numerieke token-consumptie tracking per sessie"; scope chosen 11:18 (Explore detail panel; total split into input, output, cache)
- Done when: Explore's session detail panel shows the session's total tokens and its split into input, output and cache (read and write where the harness records both), plus a small chart of use over the session's lifetime; for Claude Code and Codex the numbers equal the sums of the transcript's own usage records (fixture tests in Tests/); harnesses that record no usage show "No token data" instead of zero; the panel stays readable with VoiceOver (values as text, B-009); ./test.sh passes and an `--explore` render with a selected demo session shows the panel.
- Done when (added 2026-12-22, Steff): the selected session's numeric counter updates as usage is recorded; scanning the same data again does not increase the count, and cumulative snapshots and cache fields are not double-counted. Verify with growing transcript fixtures.
- Notes: the Codex parser skips `token_count`/`token_usage_record` today (Sources/Agents.swift ~364); Claude Code messages carry `usage`. No cost in euros (option c not chosen).
- Promoted: 2026-12-22 · by: 261222-sleek-lotus · confirmed: 2026-12-22 (Steff, in session)
- Sprint: lead 261222-jade-bamboo · worker: 261222-rapid-ravine · attempt: 1 · model: claude-opus-5-6 · branch b025
- Done: 2026-12-22 · evidence: lead viewed `--explore` renders (/tmp/b025/space-claude.png, lore-codex.png, space-nodata.png, and /tmp/lead/b025-merged.png on merged main with the bottom-left Return button): total, chart over the lifetime, input/output/cache read/cache write; Antigravity shows "No token data"; lead read Sources/Tokens.swift (incremental ledger per file by inode/size/offset, complete lines only, Claude usage keyed by message id, Codex latest cumulative snapshot with cached input split out of input); Tests/TokenTests.swift (split Claude message, Codex snapshots, growing fixtures, rescan unchanged, partial last line); worker cross-checked 544 local transcripts against an independent sum (all equal); `--scan` 0.85-0.95 s before, 0.94-0.97 s after; VoiceOver by code (values as text, chart label), not heard live; `./test.sh` 390 passed on merged main. Commits 053e80f, ad70c03. Claude subagent transcripts are not added to their parent session.
- Released: v1.9.0

### B-024 Let the user choose the corner for the Explore "Return to work" button  `P2`
- Added: 2026-12-22 · source: Steff, session 261222-sleek-lotus: "de 'escape' button locatie kiezen (nu standaard rechtsboven), eender welke hoek"
- Done when: Settings offers the four corners (top left, top right default, bottom left, bottom right) as a `SettingRow` with the control right-aligned (B-020); the choice persists across relaunch; in Explore the button sits in the chosen corner with the same margins mirrored, and overlaps neither the detail panel nor the hint line; `--explore` renders of all four corners show it; existing users keep top right; ./test.sh passes with a test for the setting's default and decoding.
- Notes: today hard-coded in Sources/Explore.swift (`ZStack(alignment: .topTrailing)`, `.padding(.top, 34).padding(.trailing, 40)`); the DetailPanel also docks right, so a right-hand corner must avoid it.
- Promoted: 2026-12-22 · by: 261222-sleek-lotus · confirmed: 2026-12-22 (Steff, in session)
- Sprint: lead 261222-jade-bamboo · worker: 261222-safe-wave · attempt: 1 · model: claude-opus-5-6 · branch b024
- Done: 2026-12-22 · evidence: lead viewed `--explore --return-corner` renders of all four corners with the Codex panel open and without selection (/tmp/b024/*-codex.png, sheet-none.png): button in the chosen corner at 34/40 pt, clear of the panel and the hint line; clock and legend shift away from a left-hand button; Settings › Overlay › Screens and coming back has a right-aligned "Return to work button" picker (/tmp/b024/settings-{light,dark}.png); worker's relaunch check on a test bundle id kept Bottom left, Steff's defaults byte-identical; Tests/ReturnCornerTests.swift (missing key gives top right, round trips) and RenderArgumentsTests; `./test.sh` passed on merged main. Commit a403aaf. Limit: a vault constellation label can sit behind a bottom-right button.
- Released: v1.9.0

### B-040 Add a Check Now button below the automatic update toggle  `P2`
- Added: 2026-12-22 · source: Steff, session 261220-tall-pearl
- Done when: Settings › General shows a right-aligned “Check Now” button directly below “Check for updates automatically”; it runs the same manual check as the menu even when the toggle is off, and does not change the toggle. Verify the Settings layout and that a simulated newer release triggers the existing update notice; `./test.sh` passes.
- Notes: follow-up to shipped B-013; reuse its manual check rather than adding a second network path.
- Promoted: 2026-12-22 · by: 261220-tall-pearl · confirmed: 2026-12-22 (Steff, in session)
- Sprint: lead 261222-jade-bamboo · worker: 261222-ready-owl · attempt: 1 · model: claude-opus-5-6 · branch b040
- Done: 2026-12-22 · evidence: lead viewed -snapshotSettings General pane light and dark (/tmp/b040/general-{light,dark}.png): Check Now right-aligned with the toggles, directly below the update toggle and its footnote; worker's live AX press with -simulatedLatestVersion 9.9.9 on a b040test bundle id showed the 9.9.9 alert and left checkForUpdates false; test Tests/UpdateCheckTests.swift:137 (toggle off and on, one fetch each, stored settings unchanged); `./test.sh` 316 passed on merged main. Commit c597025.
- Released: v1.9.0

### B-042 Remove "No account needed" from the website  `P1`
- Added: 2026-12-22 · source: Steff, 22 Dec 2026 20:05 (via orchestrator 261222-airy-grove): confusing for a standalone app, remove it; mirrors Dayshade B-064
- Done when: (1) no "No account needed" anywhere in `website/` (HTML and the unused `.no-account` CSS, and the `.download` wrapper if nothing else uses it, removed); (2) the Download for Mac buttons and their surroundings still look right at 1440 and 390 px, light and dark, live after `tools/deploy-website.sh` (`--check` passes).
- Notes: reverses B-030 criterion 3 (Steff, 22 Dec 2026 20:05).
- Promoted: 2026-12-22 · by: 261222-rapid-shoal · confirmed: 2026-12-22 (Steff, 20:05, via orchestrator)
- Sprint: lead 261222-rapid-shoal · worker: 261222-witty-nebula · attempt: 1 · model: claude-sonnet-5-6 · branch b-041
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: (1) "No account needed" 0 times in website/ and on the live page, `.no-account` 0 times in the live style.css, the `.download` wrapper and rule removed; (2) lead viewed the hero and Install section live at 1440 and 390 px, light and dark: Download for Mac, the disabled Windows button and View on GitHub sit as before. Merge 790fd70, deployed with `tools/deploy-website.sh`, `--check` passed.
- Viewports (lead, merged pages, headless Chrome CDP): home and press at 1440, 768, 600, 390, 320 px, light and dark, scrollWidth = innerWidth in 20 of 20; deploy --check in step.
- Changelog: none, website only

### B-041 Put "Report a bug" and "Suggest an idea" buttons in the website's brand bar  `P1`
- Added: 2026-12-22 · source: Steff, 22 Dec 2026 20:01 and 20:05 (via orchestrator 261222-airy-grove): an easy way to give feedback, on GitHub only, as clear buttons at the top right of the logo bar; mirrors Dayshade B-063
- Done when: (1) the brand bar on `website/index.html` keeps the CoachSteff.live logo on the left and shows two buttons on the right, "Report a bug" and "Suggest an idea", opening `https://github.com/CoachSteff/feedback/issues/new?template=bug-report-agentshade.yml` and `…?template=idea-agentshade.yml` (forms with App already set to Agentshade), never the shared `bug-report.yml`; (2) the Feedback links in the Open source section and the footer go to the same two forms instead of the repo home page; (3) README.md and CONTRIBUTING.md feedback mentions link the same two forms and both keep "no code contributions" (commit only); (4) buttons look right and stay on one line with the logo at 1440 and 390 px, light and dark, in a local preview and live after `tools/deploy-website.sh` (`--check` passes); (5) `./test.sh` passes; Sign in and Start free stay in the footer (B-030).
- Notes: website only, no app release. The app's "Send Feedback…" already opens `bug-report-agentshade.yml` (B-027, Sources/Feedback.swift).
- Promoted: 2026-12-22 · by: 261222-rapid-shoal · confirmed: 2026-12-22 (Steff, 20:05, via orchestrator)
- Sprint: lead 261222-rapid-shoal · worker: 261222-witty-nebula · attempt: 1 · model: claude-sonnet-5-6 · branch b-041
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: (1) brand bar website/index.html:39-42 with the two buttons, style.css feedback-nav rules; live HTML has `template=bug-report-agentshade.yml` and `template=idea-agentshade.yml` 3 times each (bar, Open source, footer), the shared bug-report.yml and the bare feedback repo link 0 times; (2) Open source paragraph and footer link both forms (lead read the diff); (3) README.md:38 and CONTRIBUTING.md:10-11 link both forms, "do not open pull requests" kept; (4) lead captured the live page over CDP at 1440 and 390 px, light and dark: logo and buttons on one line (button tops 18 px at 1440, 20 px at 390), scrollWidth equals the viewport; (5) `./test.sh` 302 passed on merged main; Sign in and Start free still in the footer. Merge 790fd70, deployed with `tools/deploy-website.sh`, `--check` passed. Website only, no app release.
- Changelog: none, website and repo docs only

### B-029 Use one tagline everywhere: "An idle screen for your Mac that shows your AI agents at work"  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22), via orchestrator 261222-fluid-bluff; mirrors Dayshade B-053
- Done when: (1) README's subtitle and first sentence, the website `<title>`, og:description and twitter:description carry "An idle screen for your Mac that shows your AI agents at work"; (2) the GitHub repo description of CoachSteff/agentshade says the same (`gh repo view` shows it); (3) the Homebrew cask `desc` says the same without the leading article (brew style rejects "A"/"An") and `brew style` passes; (4) `tools/deploy-website.sh --check` passes after deploy.
- Notes: "screen shade" reads as a screen dimmer on the Mac (launch plan). The About pane's `AboutInfo.tagline` follows. Repo description and cask desc are outward-facing, granted 22 Dec 2026 for v1.8.0.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: (1) live README, `<title>`, og/twitter description, hero line and About pane carry the tagline; (2) `gh repo view` shows it; (3) tap 1.8.0 (64d7cf1) desc "Idle screen that shows your AI agents at work", `brew style` no offenses; Steff, 22 Dec 2026 19:59 (via orchestrator 261222-fluid-bluff): "1a", keep that wording, since brew style rejects a platform word; (4) `tools/deploy-website.sh --check` passed after deploy. Merge ccdbe24.
- Released: v1.8.0

### B-038 Re-test the v1.8.0 release from DMG and Homebrew on a clean macOS 15 VM  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22), via orchestrator 261222-fluid-bluff; mirrors Dayshade B-057
- Done when: on a fresh Tart clone of the cached macOS Sequoia image (Gatekeeper enabled first): (1) the quarantined `releases/latest/download/Agentshade.dmg` passes spctl "Notarized Developer ID" and the app starts; (2) `brew install --cask coachsteff/tap/agentshade` installs the same version and `brew uninstall --cask agentshade` removes it; (3) both outcomes recorded with versions, and the clone deleted (the cached image stays).
- Notes: after v1.8.0. Recipe in project memory (B-014, 21 Dec 2026).
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Started: 2026-12-22
- Done: 2026-12-22 · evidence (worker 261222-prime-flow, lead checked `tart list` and the lock): fresh Tart clone, macOS 15.7.7 (24G720), Gatekeeper enabled; (1) quarantined latest/download Agentshade.dmg (sha256 31b41ec7…, equals the v1.8.0 asset): spctl "accepted, source=Notarized Developer ID", stapler OK, app 1.8.0 started after the standard first-launch prompt; (2) Homebrew 7.0.22: `brew install --cask coachsteff/tap/agentshade` gave agentshade 1.8.0, started; `brew uninstall --cask agentshade` removed it; (3) clone deleted, the cached image still listed.
- Changelog: none, internal

### B-030 Move "Sign in" and "Start free" from the website header to the footer  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22), via orchestrator 261222-fluid-bluff; mirrors Dayshade B-054
- Done when: (1) the brand bar of website/index.html keeps the CoachSteff.live logo but no longer shows "Sign in" or "Start free"; (2) both links sit in the footer; (3) ~~next to every "Download for Mac" the page says "No account needed"~~ (reversed by Steff, 22 Dec 2026 20:05: removed, see B-042); (4) checked in a local preview at 1440 and 390 px wide, and live after `tools/deploy-website.sh`.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: (1) brand bar shows only the CoachSteff.live logo (live page: no Sign in in the brand bar); (2) Sign in and Start free in the footer; (3) "No account needed" twice, at both Download for Mac buttons (live HTML count 2); (4) lead rendered 1440 and 390 px (no horizontal overflow) and checked the live page after `tools/deploy-website.sh` (check passed). Merge ccdbe24.
- Released: v1.8.0

### B-027 Point README, website and app at the shared feedback channel  `P1`
- Added: 2026-12-22 · source: Steff, launch plan "Lanceerplan Agentshade en Dayshade (herzien)" (2026-12-22), via orchestrator 261222-fluid-bluff; mirrors Dayshade B-052
- Done when: (1) README.md and CONTRIBUTING.md keep "no code contributions" but replace "do not open issues" with a link to https://github.com/CoachSteff/feedback for bug reports and ideas; (2) website/index.html has a Feedback link in the Open source section and in the footer; (3) the app has a "Send Feedback…" item in the menu and a Feedback link in Settings › About, both opening the bug-report URL of CoachSteff/feedback with App set to Agentshade, the Agentshade version and the macOS version prefilled, built by a non-view type with a unit test in Tests/; (4) `./test.sh` passes and a live click opens the right URL.
- Notes: field ids `app`, `app-version`, `macos-version`, form `bug-report.yml` (Dayshade Sources/Feedback.swift). The App prefill depends on B-028.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: (1) README.md:38 and CONTRIBUTING.md link CoachSteff/feedback, no pull requests kept (lead read the diff); (2) website Feedback link in Open source and the footer (merged with B-029, lead's 1440/390 px render); (3) `Sources/Feedback.swift` builds `…/issues/new?template=bug-report-agentshade.yml&labels=bug,agentshade&app=Agentshade&app-version=…&macos-version=…` (Tests/FeedbackTests.swift), menu "Send Feedback…" (App.swift) and Settings › About "Feedback · Report a bug"; (4) `./test.sh` 302 passed on merged main (lead); live menu click by the worker opened that URL with Agentshade, 1.7.0 and 27.0.1 filled, signed in. Merge on main after e50015d.
- Released: v1.8.0

### B-028 Make the App dropdown of the shared feedback forms prefillable from the URL  `P1`
- Added: 2026-12-22 · source: Steff, via orchestrator 261222-fluid-bluff: the Dayshade lead found the App dropdown is not prefilled from the URL
- Done when: (1) a new-issue URL for CoachSteff/feedback with App = Agentshade, opened signed in, shows the bug-report form with Agentshade chosen and both version fields filled (screenshot or DOM read recorded here); the same holds for Dayshade and for the Idea form; (2) Dayshade v1.11.0's shipped URL (`template=bug-report.yml&labels=bug,dayshade&app-version=…&macos-version=…`) still opens a working form; (3) the app-label workflow still labels a test issue with the right app, and the test issue is closed; (4) nothing else in CoachSteff/feedback changes.
- Notes: GitHub documents URL prefill by field id; a dropdown's `default` is an index in the form file. Outward-facing: granted by Steff 22 Dec 2026 for this change only.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: GitHub fills neither a dropdown from the URL nor its `default:` on page load, so CoachSteff/feedback got per-app forms bug-report-{agentshade,dayshade}.yml and idea-{agentshade,dayshade}.yml with App as a prefilled text field (commits 1a945f8, 62bdf3d, lead read them); (1) signed-in DOM reads by the worker: each per-app form shows its app (and both versions on bug reports); (2) Dayshade's shipped bug-report.yml URL unchanged and still opens with both versions; (3) test issue CoachSteff/feedback#2 labelled agentshade by the workflow and closed (lead: `gh issue view 2`); (4) shared forms, config, workflow and README untouched.
- Changelog: none, change lives in CoachSteff/feedback
- Released: v1.8.0

### B-031 Record the launch baseline: stars, downloads per release, site page views  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22), via orchestrator 261222-fluid-bluff; mirrors Dayshade B-060
- Done when: (1) `tools/launch-stats.sh` prints stars, forks and download counts per release asset (`gh api`, read only) and page views per day from the site's server log; (2) its first output is saved in `docs/launch/baseline-YYYY-MM-DD.md` before 2027-01-02; (3) rerunning it gives a comparable table; (4) agentshade.coachsteff.live logs visits without IP addresses (no client IP, no forwarded-for or other request headers; date, path, status, user agent and referrer at most; kept 90 days), the Caddy config validated before reload, and every other site on that Caddy answers the same before and after.
- Notes: visitor log granted by Steff 22 Dec 2026, same recipe as Dayshade's (project memory of Dayshade, 22 Dec). Counting starts the day the log is enabled.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: (1) `tools/launch-stats.sh` prints stars, forks, downloads per asset and page views per day (lead ran it); (2) docs/launch/baseline-2026-12-22.md; (3) rerun gives the same table columns (diffed); (4) agentshade.coachsteff.live Caddy site logs to /var/www/shared/logs/agentshade.coachsteff.live.access.log with IPs and all request headers filtered out, 90 days; `caddy validate` passed before reload; a test request logged only method, host, uri, status, size, referer, user agent; all 40 hostnames on that Caddy answered the same status and redirect before and after (diff empty). Backup agentshade.coachsteff.live.caddy.bak-20261222-log. Commit 074c202.
- Released: v1.8.0

### B-032 Neutralise logo copyright notes and credits  `P2`
- Added: 2026-12-22 · source: Steff, launch plan (2026-12-22), via orchestrator 261222-fluid-bluff; mirrors Dayshade B-050
- Done when: (1) `command grep -rniI "house of coaching\|thoc\|CoachSteff logo\|logo"` over README.md, TRADEMARKS.md, CONTRIBUTING.md, website/ and Sources/ finds no copyright or licence statement about a CoachSteff or The House of Coaching logo and no THOC credit (CHANGELOG and BACKLOG history excepted; the brand bar markup and CSS may name its own logo files); (2) TRADEMARKS.md still reserves the name CoachSteff, the "Designed by CoachSteff" signature and the brand bar logo files (`website/img/coachsteff-ink.svg`, `coachsteff.svg`, `coachsteff-mark.svg`), and no longer claims the repo ships no logo; (3) `./test.sh` passes.
- Promoted: 2026-12-22 · by: 261222-grand-pearl · confirmed: 2026-12-22 (Steff, in session)
- Started: 2026-12-22
- Done: 2026-12-22 · evidence: (1) the grep finds only shields.io `logo=` parameters, the TRADEMARKS reservation and the brand bar markup/CSS; no logo copyright note and no THOC credit (lead ran it); (2) TRADEMARKS reserves the name, the signature and website/img/coachsteff-ink.svg, coachsteff.svg, coachsteff-mark.svg, and no longer says the repo ships no logo; (3) `./test.sh` 302 passed. Merge ccdbe24.
- Released: v1.8.0

### B-022 Point the website's "Designed by CoachSteff" link at design.coachsteff.live  `P1`
- Added: 2026-12-22 · source: Steff via coordinator 261221-silver-surge (11:45): "The 'Designed by CoachSteff' should link to: https://design.coachsteff.live"
- Done when: the footer "Designed by CoachSteff" link opens https://design.coachsteff.live; nothing else in the footer changes; deployed with `tools/deploy-website.sh` (website-only grant, 22 Dec 2026).
- Done: 2026-12-22 · evidence (lead): one-line diff in website/index.html (footer `a.designed-by` href only; it has no title or aria-label naming the URL); follow-up (Steff via coordinator, 12:07): the maker section's button now links to https://design.coachsteff.live and reads "Visit design.coachsteff.live"; the header CoachSteff.live brand and Sign in links stay; ./test.sh passes; live curl shows the new href
- Changelog: none for the app; website only.

### B-021 Prepare the website for Windows and polish screenshots and Install  `P1`
- Added: 2026-12-22 · source: Steff via coordinator 261221-silver-surge (11:21): greyed-out Windows button, cast shadows like coachsteff.live, separated install options, anticipate Windows, only macOS is open source
- Done when:
  1. Hero: a disabled, greyed-out "Download for Windows" button beside "Download for Mac", with "Windows version coming soon" beside or under it; not a link, not focusable as an action, and announced as unavailable to screen readers (`aria-disabled="true"` or a non-interactive element with that text).
  2. Every screenshot (hero frame, the seven themes, Explore, the Settings pictures, the story section) has the cast shadow coachsteff.live uses: the exact `box-shadow` values copied from the live https://coachsteff.live CSS (rule and file named in the commit), not invented.
  3. Install has three clearly separated parts: Download (Mac), Homebrew, Build it yourself, with a horizontal rule between each; the Homebrew commands are no longer a note under Download.
  4. The page reads as "macOS now, Windows coming": requirements and download copy name macOS explicitly so a Windows part can slot in later; no date, no sign-up form, no new external request.
  5. It is clear that only the macOS version is open source (GPL-3.0-or-later) and the coming Windows version will not be: the Open source section, meta descriptions, the licence and purpose pills (through `tools/badges.swift` if they come from there) and README's matching lines; LICENSE and TRADEMARKS.md untouched beyond at most a one-line clarification.
  6. Captures in headless Chrome at 1440 and 390 px, light and dark, of the hero and the install section, reviewed on Opus; Lighthouse mobile (median of three) not lower than before the change; `./test.sh` passes; deployed with `tools/deploy-website.sh` only after the coordinator's go (website-only grant, 22 Dec 2026).
- Done: 2026-12-22 · evidence (lead, on b-021 7723305 plus the lead's wrap fix, merged main): 1. hero capture at 1440 and 390: greyed disabled button 'Download for Windows' (a disabled button, not a link) with 'Windows version coming soon' under it. 2. --shadow uses coachsteff.live's values from its live Base CSS (`figure img{box-shadow:var(--shadow)}`, light and dark, named in the commit), on hero, themes, story, Explore and Settings pictures. 3. install capture: Download for macOS, Homebrew (own part with Copy buttons), Build it yourself, with a rule between each; long commands now wrap and are fully readable at 1440 and 390 (coordinator's fix). 4. install lead names macOS 15 on Apple silicon and says Windows is coming soon; no date, form or new request. 5. 'Only the macOS version is open source' live; pills 'macOS code · GPL-3.0-or-later'; README matches; LICENSE and TRADEMARKS.md unchanged. 6. worker's Lighthouse mobile medians equal on main and the branch; ./test.sh 297/0 on merged main; the coordinator said go at 11:30; deployed, live and in step · commit 72a003a
- Changelog: none for the app; website and README only.

### B-020 Right-align the controls in every Settings pane  `P1`
- Added: 2026-12-21 · source: Steff via coordinator 261221-silver-surge (22:18): "all controls in the settings panes aligned to the right as much as possible", modelled on Dayshade's General pane (Dayshade B-044)
- Done when:
  1. In all seven panes (Overlay, Quiet Times, Notifications, Look, Agents, General, About) every setting row is label on the left and control on the right, all controls ending on the same trailing edge of their card (within 1 pt, measured in `-snapshotSettings -snapshotScale 2` output); segmented pickers, pop-ups, sliders, steppers and the shortcut recorder no longer sit inline after their label.
  2. Explanatory text sits under its row, left-aligned, in the secondary style, with the same spacing in every card; anything that cannot sensibly go right (e.g. the theme grid, the live preview, the agents list) is named in the commit with why.
  3. Before and after pictures of all seven panes, light and dark, at `-snapshotScale 2` with demo data, side by side with the Dayshade reference (`/tmp/b020/dayshade-general-reference.png`), reviewed on Opus; the coordinator sees them before the release.
  4. One shared row view (label, trailing control, optional footnote) used throughout; no setting lost or changed in behaviour; `./test.sh` and `./build.sh` pass; Steff's `settings.v1` byte-identical after any live check.
  5. Website and README Settings pictures that show a changed pane are retaken from the new build (same command style, demo data, made-up `--vault`, never the Quiet pane); deployed with the release.
- Notes: rows are ad hoc in `Sources/SettingsView.swift`; the B-016 shortcut card and B-017 hint live there too.
- Done: 2026-12-21 · evidence (lead, on b-020 8661ac6 and merged main): 1. after sheets of all seven panes, light and dark, at 2x: every toggle, segmented picker, slider, button and the shortcut recorder ends on the card's trailing edge (worker measured 806.5 pt in scrolling panes, 814.5 in General and Notifications, which have no scroller, so the card is 8 pt wider). 2. footnotes under the row in the secondary style; the theme grid, live preview, agents list and About text stay as they are (named in the commit). 3. before and after sheets next to the Dayshade reference reviewed by the lead on Opus and sent to the coordinator (session data b020-sheets). 4. shared SettingRow/ToggleRow/SliderRow in SettingsView.swift; ./test.sh 297/0 and ./build.sh on merged main; Steff's settings.v1 identical to the pre-test export (lead's plistlib compare). 5. website settings-look and settings-agents pictures retaken, light and dark · commit d51d5cf
- Released: v1.7.0

### B-019 Show the shade itself running in the website's top picture  `P1`
- Added: 2026-12-21 · source: Steff via coordinator 261221-silver-surge (20:48): "for the top image, just show a simulation of the app running"; corrects B-018
- Done when:
  1. The top picture shows only the shade running as on a real screen: the Deep Space map slowly turning (rings at the app's own relative speeds), the star cluster and rings alive, light moving along the paths, constellations twinkling. Nothing else: no desktop, windows, menu bar, captions, agents joining or finishing, pings or story.
  2. The motion follows the app: rotation speeds, glow, light speed and twinkle come from Sources/Scene.swift and the theme code (cite the lines in a comment), and pictures are rendered by the app with sample agents and a made-up `--vault /tmp/...` wherever possible; a frame-by-frame comparison against an app render at the same phase shows the same layout. No video, no external request, loops or runs without a visible jump.
  3. The B-018 story moves out of the top picture into a section further down (near "What it does" or "Click to explore"), starts only when that section is in view, and keeps its reduced-motion fallback.
  4. With `prefers-reduced-motion: reduce` the top shows the still `img/hero.jpg` with its alt text, and the story section shows a still too.
  5. website/ is at most 1234 KB (`du -sk website`; 984 KB before B-018 plus 250 KB); Lighthouse mobile performance at least 96 and CLS at most 0.02.
  6. Headless Chrome captures at 1440 and 390 px, light and dark, of the top picture two frames a few seconds apart and of the story section, reviewed on Opus; the lead sends two top frames and a motion description to the coordinator and deploys with `tools/deploy-website.sh` only after its reply (Steff's website-only grant of 20:12); `--check` passes and `./test.sh` passes.
- Notes: rotation is `memory.phase += dt * s.rotation` (Scene.swift:172) with rings at 0.9, 0.62 and 0.42 times the phase (Scene.swift:202); nodes sit on rings and paths join them, so rotating flat layers in CSS will tear the paths. B-018 already added 152 KB, leaving about 98 KB.
- Done: 2026-12-21 · evidence (lead, on b-019 cbe1b0f and merged main): 1. top shows only the map running (worker's frames 4 s apart; coordinator's own captures matched Steff's words); live real-time Chrome capture: timer 00:12:39 then 00:12:43 four seconds later, rings moved. 2. shade.js is a canvas port of SceneRenderer citing Scene.swift:172, :202 and the theme lines; static layers and hero.jpg rendered by the app (--time/--phase/--layer, with tests); worker's frame comparison against app renders: mean difference 0.8/255. 3. story moved to its own section above Click to explore, plays in view. 4. reduced motion shows hero.jpg and the story still (worker's captures). 5. website 1208 KB (limit 1234); Lighthouse mobile median 99, CLS 0 (worker). 6. ./test.sh 297/0 on merged main; coordinator said go at 21:14; deployed with tools/deploy-website.sh, live and in step · commit 9cc1ffd
- Released: v1.7.0

### B-018 Animate the website hero to show how Agentshade works  `P2`
- Added: 2026-12-21 · source: Steff via coordinator 261221-silver-surge (20:12)
- Done when:
  1. The hero at the top of website/index.html plays a short story over the still: three or more agents in different apps (e.g. Claude Code, Codex, Craft Agents) start one after another; the overlay comes up with the first, changes as each new one joins (its harness, model and session light up), marks them done and fades back when they stop; the cycle is 12 to 20 seconds and loops with no visible jump.
  2. It simulates the app with CSS, SVG or a small inline-free JS file layered over pictures made by the app itself (`--render`/`--explore` with sample agents and a made-up `--vault /tmp/...`), never a video and never live state; no external request is added (all new assets same-origin, `grep -n "http" ` on new files finds no fetch), and website/ grows by at most 250 KB (`du -sk website` before and after).
  3. With `prefers-reduced-motion: reduce` only the still picture shows and nothing moves; the still keeps its current alt text, decorative layers are `aria-hidden`.
  4. Captured in headless Chrome at 1440 px and 390 px wide, in light and dark colour scheme, at a moment mid-story, plus a reduced-motion capture: reviewed on Opus, nothing misaligned or clipped, text readable.
  5. Lighthouse (headless Chrome, mobile preset) on the local site before and after: performance score drops by at most 3 points, CLS stays at or below 0.02; numbers reported.
  6. `./test.sh` passes; deployed with `tools/deploy-website.sh` (lead, under Steff's website-only grant of 21 Dec 2026) and `--check` passes; the live page plays the animation.
- Notes: hero is `website/img/hero.jpg` (2400 x 1500, 297 KB) in `figure.screen` at index.html:71-74; frame CSS at style.css:121; the page already honours reduced motion at style.css:88. If a render flag is needed for the frames, that app change merges without a release.
- Done: 2026-12-21 · evidence (lead, on b-018 dedcf50 and merged main): 1. 16 s loop, Claude Code, Codex, Craft Agents join, marked done, fade to desktop, 0% and 100% states identical (style.css timeline comment); lead's headless capture at 9.5 s shows Craft Agents joining. 2. four frames from --render with sample agents and a made-up vault (new render-only --agents/--done with tests); no video, no external URL in hero.js; website 984 KB to 1136 KB (+152). 3. reduced-motion capture shows only the still; story layer aria-hidden, alt kept. 4. worker captures at 1440/390, light and dark, reviewed by the lead on Opus via contact sheets. 5. Lighthouse mobile, lead's run after: performance 99, CLS 0 (worker: median 99 before and after). 6. ./test.sh 282/0 on merged main; tools/deploy-website.sh live and in step; live capture at 12.5 s shows the story · commit 3e49aca
- Released: v1.7.0

### B-017 Handle a shortcut that another app already holds  `P3`
- Added: 2026-12-21 · source: sprint 261221-lean-spring, B-016 review
- Done when:
  1. A short spike note in `docs/shortcut-clash.md` records what was tested on this Mac, with commands: two processes (a test helper and a test build, never Steff's copy) registering the same keys with `RegisterEventHotKey`; the return codes, and which process gets the press (first, last or both); and whether any public, permission-free, side-effect-free API (`CopySymbolicHotKeys`, Carbon event status, NSEvent monitors, a listen-only event tap) can tell that another process holds the keys. It ends with the decision: detect, or say honestly that it cannot be detected.
  2. If detection is reliable and needs no new permission and sends no keystrokes: choosing keys another process holds shows the "Another app already uses" warning and the previous shortcut stays, verified live against a helper process holding ⌃⌥⌘K. Otherwise: no message claims "Another app already uses" for a case that is really an in-process refusal; the in-process refusal gets a truthful message; Settings › Overlay's hint says macOS does not tell apps about other apps' shortcuts and to choose other keys if the overlay does not respond; README and docs/ARCHITECTURE.md say the same.
  3. `Tests/ShortcutTests.swift` covers the chosen behaviour, including the message texts; `./test.sh` and `./build.sh` pass.
  4. Settings › Overlay captured at `-snapshotScale 2` in light and dark in the changed state (and with the warning, if one remains), reviewed on Opus.
  5. Every live check holds `/tmp/agentshade-app.lock`, uses ⌃⌥⌘K or another key Steff's copy does not use, and leaves Steff's `settings.v1` byte-identical to an export taken before (compared and reported).
  6. If the website names the clash warning, `website/` is updated in the same branch; not deployed (no release grant this round).
- Notes: today the warning text is at `Sources/Shortcut.swift:99` and `:217`, the system list at `:180`, the test registrar in `Sources/Snapshot.swift:147`; ARCHITECTURE.md:44 already states the limitation.
- Promoted: 2026-12-21 · by: 261221-lean-spring · scope: coordinator 261221-silver-surge (Steff, 19:54)
- Done: 2026-12-21 · evidence (lead, on b-017 a501201 and merged main): 1. docs/shortcut-clash.md: plain RegisterEventHotKey returns 0 in both processes and both get every press; with kEventHotKeyExclusive a second exclusive registration gets -9878; CopySymbolicHotKeys, NSEvent monitors and listen-only taps cannot tell without permission or a press; decision: detect the exclusive case, be honest about the rest. 2. exclusive try then plain registration (never keeps keys exclusively); warning 'Another app already uses' only for an exclusive holder, own refusal reads 'macOS did not accept' (Shortcut.swift:103-104, :224-225); hint in Settings, README and ARCHITECTURE; worker verified the launch path live against an exclusive helper. 3. ShortcutTests cover both texts and the hint; ./test.sh 272/0, ./build.sh on merged main. 4. Overlay pane light/dark with hint and with warning reviewed by the lead on Opus. 5. live runs under lock with ⌃⌥⌘K/L; Steff's settings.v1 identical to the pre-test export (lead's plistlib compare). 6. website does not name the warning, no change · commit 7374a63
- Notes: the recorder never receives keys another process holds, so the warning is reachable live only at launch; covered by unit tests.
- Released: v1.6.1

### B-014 Offer an install and update through Homebrew  `P2`
- Added: 2026-12-21 · source: Steff, session 261221-azure-heath
- Done when:
  1. `CoachSteff/homebrew-tap` (public, the same tap Dayshade will use: one tap holds many casks) has `Casks/agentshade.rb`: the versioned `Agentshade-X.Y.Z.dmg` from the GitHub release with its sha256, `depends_on macos: ">= :sequoia"` and `arch: :arm64`, `livecheck` on GitHub releases, and `zap` for `io.github.coachsteff.agentshade`'s preferences.
  2. `brew audit --cask --strict --online coachsteff/tap/agentshade` and `brew style` pass.
  3. On a fresh Tart clone of macos-sequoia-vanilla: `brew install --cask coachsteff/tap/agentshade` installs to /Applications and the app launches without a Gatekeeper block; with the cask set one version back, `brew upgrade --cask agentshade` brings it to the current release; `brew uninstall --zap` removes it.
  4. The `release` steps (AGENTS.md) bump the cask's version and sha256 after each release, ideally by a script with a `--check` that compares the cask to the latest release.
  5. README and website show `brew install --cask coachsteff/tap/agentshade` beside the DMG download, and that `brew upgrade` updates it; the site is deployed with `tools/deploy-website.sh` and `--check` passes.
- Notes: the tap does not exist on GitHub yet (checked 2026-12-21) and Dayshade's backlog has no item for it; whichever app goes first creates it with a README listing both casks. Creating the repo, pushing the cask and deploying the site are outward-facing: they need Steff's grant per sprint.
- Promoted: 2026-12-21 · by: 261221-azure-heath · confirmed: 2026-12-21 (Steff, in session)
- Started: 2026-12-21
- Done: 2026-12-21 · evidence (lead): 1. public CoachSteff/homebrew-tap, Casks/agentshade.rb with versioned DMG url and sha256, arch arm64, macos :sequoia (brew style rejects the >= form), livecheck github_latest, zap of the preferences plist; README lists the casks. 2. brew audit --cask --strict --online exit 0; brew style 3 files, no offenses. 3. worker in a fresh sequoia-vanilla Tart VM: install, Gatekeeper accepted, 1.5.0 to 1.5.1 upgrade, uninstall --zap; lead in a second fresh VM after the release: brew install --cask coachsteff/tap/agentshade put 1.6.0 in /Applications, spctl accepted (Notarized Developer ID), app running, VM deleted. 4. tools/update-cask.sh bumped the cask to 1.6.0 (tap 01f2542), --check: in step 1.6.0, checksum matches. 5. README and website show the brew lines; deploy-website.sh: live and in step, shows v1.6.0 · commit 9c14fe5
- Notes: --check reads GitHub's cached raw file and release API, so it can report the old version for a few minutes after a bump.
- Released: v1.6.0

### B-016 Let the user choose their own keyboard shortcut for the overlay  `P3`
- Added: 2026-12-21 · source: Steff, session 261221-azure-heath
- Done when:
  1. Settings › Overlay replaces the fixed "Shortcut ⌃⌥⌘A" label with a shortcut recorder for show/hide the overlay (the only shortcut that can be set, per Steff); the default stays ⌃⌥⌘A, it can be cleared, and the choice persists across restarts.
  2. A new shortcut takes effect at once, without restarting, and the menu's Show Overlay Now item shows the chosen keys.
  3. When `RegisterEventHotKey` refuses the shortcut (another app holds it) or it is one the system reserves, Settings shows a warning naming the problem and the previous shortcut stays active.
  4. `./test.sh` covers storing, defaulting, clearing and the refused-registration path (injected registrar); Settings › Overlay captured in light and dark, with and without the warning, reviewed on Opus; `./build.sh` passes; README describes the shortcut.
  5. The website says the shortcut can be changed in Settings (the tip at `website/index.html:84` names ⌃⌥⌘A as the default); any Settings picture on the site that shows the Overlay pane is retaken from the new build with demo data; the site is deployed with `tools/deploy-website.sh` and `--check` passes.
- Notes: today the shortcut is fixed in `Sources/HotKey.swift:12`, shown in the menu at `Sources/App.swift:434`, with only an on/off toggle at `Sources/SettingsView.swift:238`.
- Promoted: 2026-12-21 · by: 261221-azure-heath · confirmed: 2026-12-21 (Steff, in session)
- Started: 2026-12-21
- Done: 2026-12-21 · evidence (lead, on b-016 37d6bda and merged main): Shortcut card with recorder and clear button in Settings › Overlay (four 2x pictures, light and dark, with and without warning, reviewed by the lead on Opus); merged build's menu shows Show Overlay Now with ⌃⌥⌘A (AX cmdChar A, mods 6); worker's live run: ⌃⌥⌘K recorded, applied at once, persisted across relaunch, cleared to none; ⌘Q, a System Settings shortcut and ⇧K refused with a warning and the previous shortcut kept; Steff's settings.v1 identical to the pre-test export; Tests/ShortcutTests.swift with an injected refusing registrar; website tip at index.html:84 updated, no website picture shows the Overlay pane; ./test.sh 265/0 and ./build.sh on merged main · commit dda62f9
- Notes: RegisterEventHotKey refuses only keys held inside the same process; a shortcut another app holds is not detected (follow-up B-017).
- Released: v1.6.0

### B-009 Make Explore usable with the keyboard and VoiceOver  `P2`
- Added: 2026-12-21 · source: Dayshade B-007, session 261220-tall-pearl
- Done when: without a mouse, a user can select a session, harness or model, read its details and return to work; VoiceOver exposes named targets, selection and status. Verify with demo agents and confirm Esc still dismisses and ordinary typing does not reach the underlying app.
- Notes: `Sources/Explore.swift` selects Canvas targets by hover/click; `Sources/App.swift` currently swallows unmodified key presses in Explore.
- Promoted: 2026-12-21 · by: 261220-tall-pearl
- Started: 2026-12-21
- Done: 2026-12-21 · evidence (lead, on b-009 f63d757): live build, keys only: Tab moved to a session (AXSelected), Return opened its panel (Close details present), Esc closed the panel, second Esc dismissed Explore (no AX buttons left); AX exposes named buttons per session (title, activity, harness, model), harness and model (n of m sessions working); worker's live check with TextEdit underneath: letters did not reach it; demo agents covered by Tests/ExploreFocusTests.swift; --explore --focus picture shows the focus ring; ./test.sh 209/0 and ./build.sh on merged main · commit d9becfd
- Released: v1.6.0

### B-015 Open Settings › About from "About Agentshade"  `P3`
- Added: 2026-12-21 · source: Steff, session 261221-azure-heath
- Done when: clicking "About Agentshade" in the menu opens Settings on the About pane and brings the window to the front, also when Settings is already open on another pane; `orderFrontStandardAboutPanel` is no longer called (`grep` finds nothing); anything only the old panel showed, such as `AboutInfo.credits`, appears in the About pane; About pane captured in light and dark and reviewed on Opus; `./test.sh` and `./build.sh` pass.
- Notes: `showAbout()` is at `Sources/App.swift:360`, the credits at `Sources/AboutInfo.swift:43`.
- Promoted: 2026-12-21 · by: 261221-azure-heath · confirmed: 2026-12-21 (Steff, in session)
- Started: 2026-12-21
- Done: 2026-12-21 · evidence (lead, on b-015 1f38cca): live copy opened on Look with Finder in front, menu About Agentshade pressed via AX: window title About, About row selected, app frontmost; grep orderFrontStandardAboutPanel Sources finds nothing; About pane shows name, icon, version and build, tagline, Designed by, copyright, licence and links (credits had no other use and were removed); about light and dark at 2x reviewed by the lead on Opus, no clipping; Tests/SettingsNavigationTests.swift, ./test.sh 168/0 and ./build.sh on merged main · commit be6b46d
- Released: v1.6.0

### B-006 Report render command errors without crashing or launching the app  `P3`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl; refined 2026-12-21 from Dayshade B-006
- Done when: a valid `--render out.png --size 640x400` writes a 640 × 400 PNG; a missing output path or missing, malformed, non-positive, non-finite or out-of-range `--size` value exits 2 with stderr; a failed write exits 1 with the destination and reason. Error cases produce no image, do not crash or open a window, and are covered by regression tests.
- Notes: the fresh build trapped with exit 133 on `--render invalid.png --size 1280`. `Sources/main.swift` indexes dimensions unchecked, falls through to normal launch if the output path is absent, and force-tries the write. Dayshade commit `c01231b` separates argument validation from rendering.
- Promoted: 2026-12-20 · by: 261220-tall-pearl
- Started: 2026-12-21
- Done: 2026-12-21 · evidence (lead, on b-006 7b3c540): 640x400 render exits 0 and sips reads 640x400; missing path, missing value, 1280, abcxdef, 0x400, -640x400, infx400, nanx400, 100000x100000 each exit 2 with one stderr line and no file; missing directory exits 1 naming the destination; no try! in the render path; Tests/RenderArgumentsTests.swift, ./test.sh 161/0 on merged main; ./build.sh passes · commit 11add11
- Released: v1.6.0

### B-013 Offer manual and automatic GitHub update checks  `P3`
- Added: 2026-12-21 · source: Dayshade B-020 and Steff's approval of manual and automatic checks, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand, round 3; mirrors Dayshade B-020):
  1. The menu has Check for Updates…; Settings › General has "Check for updates automatically", on by default like Dayshade; automatic checks run at most once per 24 hours (last check kept in user defaults), manual checks work with the toggle off.
  2. A check sends exactly one `GET https://api.github.com/repos/CoachSteff/agentshade/releases/latest` with `User-Agent: Agentshade/<version>`, no cookies, no transcript, vault or calendar data; it reads only `tag_name` and `html_url`; offline or an error changes nothing and shows nothing.
  3. A newer version shows "Update to x.y.z available…" in the menu and the same line with a View Release button in Settings › About; both open the release page; nothing is downloaded or installed.
  4. `./test.sh` covers version comparison, the 24-hour schedule, automatic off, and failures without network (injected fetcher); `-simulatedLatestVersion 9.9.9` makes the notice appear without network for snapshots.
  5. README and website replace "has no network code" with what is requested and when; Settings › About and the menu with the notice captured (light and dark) and reviewed on Opus.
- Promoted: 2026-12-21 · by: 261220-tall-pearl · confirmed: 2026-12-21 (Steff, in session)
- Done: 2026-12-21 · evidence: UpdateCheck ported from Dayshade; only network code is one ephemeral GET to api.github.com/repos/CoachSteff/agentshade/releases/latest (no cookies, cache or body); `./test.sh` 141/141 incl. comparison, 24 h schedule, auto off, failures; About (9.9.9 notice, View Release) and General (toggle on) pictures reviewed on Opus; real request returned v1.4.0, no notice; README and site text replaced · commit 5c799d2
- Released: v1.5.0
- Changed: 2026-12-21 · automatic check off by default (Steff, in session) · Released: v1.5.1

### B-011 Draft a one-page AgentShade site using demo data  `P3`
- Added: 2026-12-21 · source: Dayshade B-013, B-017, B-019, B-021 and B-023, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand, round 2; Steff: mirror https://dayshade.coachsteff.live and publish):
  1. `website/` is a static one-pager in the structure and style of Dayshade's `website/` (no build step, relative paths, no analytics or third-party scripts), with AgentShade's own content: what it does, supported Macs (Apple silicon, macOS 15 or later), privacy, the signed download as main button plus build-from-source, licence (GPL v3 or later) and the full Designed by CoachSteff signature.
  2. Every image uses demo agents and a made-up vault: hero from `--render`, Explore from `--explore`, Settings in light and dark from B-010's snapshots; favicon, apple-touch-icon and og image present.
  3. Layout and contrast checked at 390 px and 1440 px in light and dark with `playwright screenshot --channel=chrome --color-scheme=light|dark`; the lead reviews the eight pictures on Opus.
  4. `tools/deploy-website.sh` rsyncs only `website/` to `hostinger-web:/var/www/sites/agentshade.coachsteff.live/public/`, and `--check` verifies live equals `website/`, shows the version from `build.sh` and the download link; AGENTS.md points to it.
  5. https://agentshade.coachsteff.live serves the page over HTTPS with the current version and a working download link (lead deploys, after the release).
- Promoted: 2026-12-21 · by: 261220-tall-pearl · confirmed: 2026-12-21 (Steff, in session)
- Released: v1.4.0
- Done: 2026-12-21 · evidence: `website/` mirrors Dayshade's (984 KB, no third-party scripts); 8 playwright pictures (390/1440, light/dark) reviewed on Opus, demo data only; `tools/badges.swift --check` in `./test.sh`; Caddy site created on hostinger-web; `tools/deploy-website.sh` reports live in step, https://agentshade.coachsteff.live shows v1.4.0 and the download link, http redirects 308 · commit 87af520, release v1.4.0

### B-012 Offer a signed and notarised Mac download  `P2`
- Added: 2026-12-21 · source: Dayshade B-014, B-018, B-019 and B-022, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand, round 2):
  1. `./build.sh` with no argument still builds and ad-hoc signs without any credentials; `./build.sh release` signs with the Developer ID identity (hardened runtime, secure timestamp, the entitlements the app needs, e.g. calendars), notarises with the notarytool keychain profile, staples, and writes `build/Agentshade.dmg` (with an Applications link), `build/Agentshade-X.Y.Z.dmg` and `build/Agentshade-X.Y.Z.zip`.
  2. `codesign --verify --deep --strict`, `spctl -a -vv` (app) and `spctl -a -vv -t open --context context:primary-signature` (DMG) report Notarized Developer ID; `xcrun stapler validate` passes on app and DMG.
  3. On a fresh Tart clone of macos-sequoia-vanilla with Gatekeeper enabled, a quarantined copy of the DMG opens, installs to Applications and launches without a Gatekeeper block; the demo overlay (`-showOverlay YES`), Esc, the menu bar menu and Settings work; screenshots reviewed on Opus.
  4. README leads with the download link `https://github.com/CoachSteff/agentshade/releases/latest/download/Agentshade.dmg` and keeps the build-from-source instructions; README and AGENTS.md name `./build.sh release`.
  5. After the lead's release: the public `latest/download/Agentshade.dmg` link serves the same bytes as the build (shasum), and a downloaded, quarantined copy passes `spctl`.
- Decision: 2026-12-21 · Steff approved using her Developer ID and Apple notarisation to publish the downloadable GitHub release.
- Promoted: 2026-12-21 · by: 261220-tall-pearl · confirmed: 2026-12-21 (Steff, in session)
- Released: v1.4.0
- Done: 2026-12-21 · evidence: `./build.sh release` v1.4.0 notarised (both submissions Accepted), app and DMG `spctl` Notarized Developer ID and stapled; plain build ad hoc; VM test on fresh macOS 15.7.7 with Gatekeeper on (screenshots reviewed on Opus); README Download section; public `releases/latest/download/Agentshade.dmg` sha256 40652ef7… equals the build and a quarantined download passes `spctl` · commit b96e32c, release v1.4.0

### B-010 Make Settings snapshots reliable in light and dark  `P3`
- Notes: 2026-12-21, sprint 261221-spry-sand: snapshots draw a blank sidebar for every pane, and `-settingsPane look` captured General on main; `-snapshotAppearance light|dark` now exists (B-008).
- Added: 2026-12-21 · source: Dayshade B-011, B-012 and B-013, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand, round 2):
  1. `-snapshotSettings out.png -settingsPane <pane> -snapshotAppearance light|dark` shows the requested pane (all seven panes: overlay, quiet, notify, look, agents, general, about) with the sidebar drawn and that pane selected, in both appearances.
  2. Snapshots use demo agents, leave the system appearance and the saved defaults byte-identical, and need no screen recording.
  3. An optional `-snapshotScale 2` gives retina pictures for the website.
  4. Labels, selection and controls are legible in all 14 pictures, compared against one `screencapture -l` of the real window per appearance; the lead reviews them on Opus. README documents the repeatable check; `./test.sh` and `./build.sh` pass.
- Promoted: 2026-12-21 · by: 261220-tall-pearl · confirmed: 2026-12-21 (Steff, in session)
- Done: 2026-12-21 · evidence: worker's 14 pane pictures plus lead's own look/notify in light and dark show the sidebar with the requested pane selected, reviewed on Opus; `-settingsPane bogus` exits 2 with the valid list; defaults byte-identical, system appearance unchanged; `-snapshotScale 2` gives 1760x1560; screencapture comparison identical; `./test.sh` 76/76, `./build.sh` ok · commit cef1e3f (merge on main)
- Changelog: none, internal
- Released: v1.4.0

### B-005 Flush grouped notifications when the last agent stops  `P2`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand):
  1. The grouping decision lives in a testable type outside the views; `./test.sh` covers: A is eligible and finishes while B works, then B stops too soon to announce, giving exactly one grouped alert that names A, delivered once all real agents stop; the next busy period starts with an empty batch; a quiet timeout is not worded as a completed turn; notifications off, or the away-only condition failing at delivery, gives no alert.
  2. `./test.sh` and `./build.sh` pass.
- Notes: code review of `Sources/App.swift` and `Sources/Agents.swift`: an empty eligible-finish list returns before the idle flush, so earlier completions can be omitted or carried into a later batch.
- Promoted: 2026-12-20 · by: 261220-tall-pearl
- Notes: 2026-12-21 attempt 1 (261221-warm-cedar, Sonnet, 8028ca5) failed one criterion: grouped titles of 2+ runs say "All N agents are done" even when some went quiet.
- Done: 2026-12-21 · evidence: NotificationTests in `./test.sh` cover A eligible + B too short giving one grouped alert naming A once all stop, empty next batch, quiet runs never called done (single, mixed "1 done, 1 went quiet", all-quiet), off and away-at-delivery give none, per-session mode unchanged; 57/57 on main, `./build.sh` ok · commits 8028ca5, 24b4328 (merge 3705647)
- Released: v1.3.0

### B-004 Keep the overlay state consistent when no display is available  `P2`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand):
  1. Choosing the overlay displays and reconciling windows is a pure function over a list of display IDs, `everyDisplay` and the main display, tested in `./test.sh`: an empty list gives no windows and no crash in both modes; going from list A to list B leaves exactly one window per intended display and retires the rest; display sleep blocks opening when work starts, and after wake a manual open and dismiss work.
  2. The app observes display-configuration changes and reconciles while showing; the unchecked `NSScreen.screens[0]` fallback is gone.
  3. Live check on this Mac (lead): `-showOverlay YES` shows the overlay, Esc dismisses it, and the app keeps running. Physical hot-plug is checked only by simulation and is recorded as such.
- Notes: `Sources/App.swift` has a sleep check only in the idle path, an unchecked main-display fallback, and no display-change reconciliation. See Dayshade B-008 (commit `ee3da2a`) for lifecycle tests; AgentShade need not copy Dayshade's wallpaper observers.
- Promoted: 2026-12-20 · by: 261220-tall-pearl
- Done: 2026-12-21 · evidence: `./test.sh` DisplayTests (empty list both modes, A to B reconcile, asleep blocks open, wake then open and dismiss) pass, 39/39 on main; `grep 'screens\[0\]' Sources` empty; `didChangeScreenParametersNotification` reconciles (App.swift); lead live check: `-showOverlay YES` gave 2 windows on 2 displays, Esc gave 0, process alive; physical hot-plug and real display sleep simulated only · commit 691ad14 (merge b1d8cd3)
- Released: v1.3.0

### B-003 Keep pending tool runs visible for their full grace period  `P1`
- Added: 2026-12-20 · source: v1.2.0 app review, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand):
  1. `./test.sh` has fixtures for Codex and Antigravity transcripts (and a Claude Code one as a regression check) whose last step is a pending tool and whose modification time is set to 660 s ago: each reads working. At 901 s none reads working.
  2. An ended-turn transcript last written 660 s ago is not returned (the 10-minute history window holds).
  3. `./test.sh` and `./build.sh` pass; `--scan` still runs on this Mac.
- Notes: a synthetic Codex scan showed a pending tool at 550 seconds but omitted one at 660 seconds; the file age filter runs before the pending-tool check in `Sources/Agents.swift`. The Antigravity transcript scan uses the same cutoff.
- Promoted: 2026-12-20 · by: 261220-tall-pearl
- Done: 2026-12-21 · evidence: fresh clone `./test.sh` 16/16; PendingTests run against pre-fix scanner fail exactly on Codex and Antigravity pending at 660 s (2 failed), pass with fix; 901 s none working; ended turns at 660 s not returned (Codex, Claude Code, Antigravity); `./build.sh` ok, `--scan` runs · commit d49cd42 (merge 43d2818)
- Released: v1.3.0

### B-008 Add a branded About pane to Settings  `P2`
- Added: 2026-12-21 · source: Dayshade B-010, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand):
  1. The Settings sidebar lists About last; `-snapshotSettings out.png -settingsPane about` captures it.
  2. Version, build, icon, attribution and copyright come from one shared definition, read from the bundle's Info.plist, and both the menu's About panel and the pane use it (a single definition is found with `grep`).
  3. The pane shows GPL v3 or later (AgentShade's own licence, not Dayshade's), with clickable links to https://github.com/CoachSteff/agentshade and https://coachsteff.live.
  4. App-window-only captures of the pane in light and in dark show every label and link legibly, without changing the system appearance (for example with a snapshot appearance flag); the screenshots are reviewed on Opus.
- Promoted: 2026-12-21 · by: 261220-tall-pearl
- Done: 2026-12-21 · evidence: `Pane` enum lists `about` last (SettingsView.swift:5); grep finds Info.plist reads only in AboutInfo.swift:19-24, used by showAbout() and the pane; lead's own `-snapshotSettings … -settingsPane about -snapshotAppearance light|dark` captures reviewed on Opus, all labels and links legible; defaults byte-identical, system appearance unchanged; `./test.sh` and `./build.sh` pass on main · commit ddf3232 (merge 532241e)
- Released: v1.3.0

### B-007 Add a local regression test runner  `P2`
- Added: 2026-12-21 · source: Dayshade B-009 and v1.7.0 `test.sh`, session 261220-tall-pearl
- Done when (sharpened 2026-12-21, sprint 261221-spry-sand):
  1. `./test.sh` exits 0 on a fresh `git clone` into /tmp, using only `swiftc`: it compiles `Sources/*.swift` except `main.swift` with `Tests/*.swift` into `build/AgentshadeTests` and runs it.
  2. Synthetic fixtures (written to a temp dir by the tests, or under `Tests/Fixtures/`) cover: a Claude Code turn with a pending tool reads working; an ended turn (`end_turn`) and a Codex `task_complete` read not working; a Craft `session.jsonl` plus an SDK transcript sharing `sdkSessionId` yield exactly one session with Craft's name.
  3. `TranscriptScanner` takes its root directory as a parameter (default the home folder); no test touches the real home folder, `UserDefaults.standard` or a notes vault.
  4. Flipping any one assertion makes `./test.sh` exit nonzero.
  5. README explains `./test.sh` and where tests live; `AGENTS.md` gets a pointer line; `./build.sh` still builds and `--scan` still runs.
- Promoted: 2026-12-21 · by: 261220-tall-pearl
- Done: 2026-12-21 · evidence: fresh clone `./test.sh` 7 passed exit 0; flipped pending assertion gives 1 failed exit 1; tests use `TranscriptScanner(root:)` temp dir, no home/defaults/vault refs in Tests/; `./build.sh` ok, `--scan` runs; README Tests section, AGENTS.md pointer · commit c1a543f (merge f12b6da)
- Changelog: none, internal
- Released: v1.3.0

### B-002 Add a Christmas theme  `P2`
- Added: 2026-12-19 · source: Steff
- Done when: `--render --theme christmas` draws the theme with the legend and captions readable, and Settings › Look lists it.
- Done: 2026-12-19 · evidence: 2560x1600 render checked by eye; Look pane snapshot shows the seventh card; frame time level with aurora (0.28 s against 0.27 s).
- Released: v1.2.0

### B-001 Bring the repo to the public-repo standard and switch to releases  `P2`
- Added: 2026-12-13 · source: Steff, rule R27 and the public-repo standard (session 261213-ivory-flint)
- Done when:
  1. The `go-public` skill's scan (secrets in tree and history, client and partner names, names of Steff's other apps, home paths) finds nothing, or what it found is removed.
  2. The existing copyleft licence stays (Steff, 13 Dec 2026: keep GPL/AGPL), in the name of Steff Vanhaverbeke, and `gh repo view --json licenseInfo` names it.
  3. `TRADEMARKS.md` reserves the CoachSteff name, logos, marks and the "Designed by CoachSteff" signature; bundled third-party code carries its own licence file, checked on its registry.
  4. `CONTRIBUTING.md` and a notice under the README title say: an example for educational purposes, copy and adapt freely, no issues or pull requests; GitHub issues are switched off.
  5. `CHANGELOG.md` follows Keep a Changelog, the manifest carries the version, and a first annotated tag with a GitHub release exists (`release` skill); `AGENTS.md` points to the release process.
- Notes: do this the next time someone works on this repo (Steff, 13 Dec 2026: no big-bang rollout). Reference: CoachSteff/designed-by-coachsteff.
- Done: 2026-12-15 · evidence: scan of tree and history found no secrets, emails or home paths; `LICENSE` (GPL-3.0) unchanged; `TRADEMARKS.md`, `CONTRIBUTING.md`, README notice, `CHANGELOG.md` in Keep a Changelog, tags v1.0.1 and v1.1.0 with GitHub releases, issues off.
- Released: v1.1.0

## Dropped

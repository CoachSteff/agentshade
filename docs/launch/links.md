# Tagged links per launch channel

One link to https://agentshade.coachsteff.live for each place, so that `tools/launch-stats.sh` can count page views per `utm_source`.

The convention is the one used for coachsteff.live: LeftBrain `_CONTEXT/coachsteff/growth-measurement.md` and the Studio's `docs/utm/en.md`.

- `utm_source`: where people click. The Studio's channel id where it has one (`linkedin-profile`, `x`, `bluesky`), otherwise the place's site name. The Studio has no id per subreddit (only `reddit`), so the two subreddits are `reddit-claudeai` and `reddit-claudecode`.
- `utm_medium`: what kind of place it is, from the closed set `social`, `video`, `email`, `partner`, `qr`. Here: `social` for Product Hunt and the social networks, `partner` for directories, lists and the press kit.
- `utm_campaign`: `agentshade-launch-2027-01` in every link.
- `utm_content`: optional, which post or spot.
- Lower case, words joined with hyphens, never personal data.

Nothing already published was changed: listings and pull requests keep the links they were sent with ([listings.md](listings.md)). Views from those show as `(none)`.

## Launch and social

| Channel | Tagged link | Note |
|---|---|---|
| Product Hunt | `https://agentshade.coachsteff.live/?utm_source=producthunt&utm_medium=social&utm_campaign=agentshade-launch-2027-01` | Launch on 2027-01-02 (B-044) |
| LinkedIn (personal profile) | `https://agentshade.coachsteff.live/?utm_source=linkedin-profile&utm_medium=social&utm_campaign=agentshade-launch-2027-01` | Studio channel id |
| X | `https://agentshade.coachsteff.live/?utm_source=x&utm_medium=social&utm_campaign=agentshade-launch-2027-01` | Studio channel id |
| Bluesky | `https://agentshade.coachsteff.live/?utm_source=bluesky&utm_medium=social&utm_campaign=agentshade-launch-2027-01` | Studio channel id |
| r/ClaudeAI | `https://agentshade.coachsteff.live/?utm_source=reddit-claudeai&utm_medium=social&utm_campaign=agentshade-launch-2027-01` | One source per subreddit |
| r/ClaudeCode | `https://agentshade.coachsteff.live/?utm_source=reddit-claudecode&utm_medium=social&utm_campaign=agentshade-launch-2027-01` | One source per subreddit |

## Directories, lists and press

| Channel | Tagged link | Note |
|---|---|---|
| awesome-mac (jaywcjlove) | `https://agentshade.coachsteff.live/?utm_source=awesome-mac-jaywcjlove&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. Already submitted with the untagged site link |
| awesome-swift-macos-apps | `https://agentshade.coachsteff.live/?utm_source=awesome-swift-macos-apps&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. The submitted entry links the GitHub repository, not the site |
| macos-apps (gendotnew) | `https://agentshade.coachsteff.live/?utm_source=macos-apps-gendotnew&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. Already submitted with the untagged site link |
| mac-apps (jeffreyjackson) | `https://agentshade.coachsteff.live/?utm_source=mac-apps-jeffreyjackson&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. The submitted entry links the GitHub repository, not the site |
| awesome-swiftui | `https://agentshade.coachsteff.live/?utm_source=awesome-swiftui&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. The submitted entry links the GitHub repository, not the site |
| awesome-mac (abordage) | `https://agentshade.coachsteff.live/?utm_source=awesome-mac-abordage&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. The submitted entry links the GitHub repository, not the site |
| Mac-Menubar-Megalist | `https://agentshade.coachsteff.live/?utm_source=mac-menubar-megalist&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. The submitted entry links the GitHub repository, not the site |
| open-source-mac-os-apps | `https://agentshade.coachsteff.live/?utm_source=open-source-mac-os-apps&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | Waiting for stars. The entry prepared in listings.md has the untagged link: use this one when opening it |
| awesome-swift (matteocrippa) | `https://agentshade.coachsteff.live/?utm_source=awesome-swift-matteocrippa&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | Waiting for stars |
| awesome-mac-open-source (simonsruggi) | `https://agentshade.coachsteff.live/?utm_source=awesome-mac-open-source&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | Waiting for stars and repository age |
| awesome-open-source-mac-apps (onmyway133) | `https://agentshade.coachsteff.live/?utm_source=awesome-open-source-mac-apps&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | Waiting for stars |
| awesome-macOS (iCHAIT) | `https://agentshade.coachsteff.live/?utm_source=awesome-macos-ichait&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | Skipped: only collaborators may open pull requests |
| AlternativeTo | `https://agentshade.coachsteff.live/?utm_source=alternativeto&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. Submitted; listings.md does not record the website link sent, so take it as untagged |
| MacUpdate | `https://agentshade.coachsteff.live/?utm_source=macupdate&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. Submitted; listings.md does not record the website link sent, so take it as untagged |
| MacBase | `https://agentshade.coachsteff.live/?utm_source=macbase&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. The listing page links the untagged site (plus its own `?ref=macbase.app`) |
| Mac App Supply | `https://agentshade.coachsteff.live/?utm_source=mac-app-supply&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | For new or edited entries. Already submitted with the untagged site link |
| MacNative | `https://agentshade.coachsteff.live/?utm_source=macnative&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | Parked, not sent yet |
| Press kit | `https://agentshade.coachsteff.live/?utm_source=press-kit&utm_medium=partner&utm_campaign=agentshade-launch-2027-01` | Given to journalists and writers. Add `&utm_content=<spot>` to tell spots apart, for example `&utm_content=fact-sheet` |

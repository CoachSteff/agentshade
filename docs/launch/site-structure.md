# Website and docs structure: Agentshade and Dayshade

Compared on 23 December 2026 (backlog item B-061): both live sites, both `website/` folders, both READMEs and both `docs/` folders. Dayshade was only read.

‘Planned’ means Dayshade's backlog already holds the change (items B-071 to B-078, in progress there). ‘In progress’ means another Agentshade item adds it.

## Comparison

| Aspect | Agentshade | Dayshade | Action |
|---|---|---|---|
| Brand bar buttons | Documentation, Report a bug, Suggest an idea | Report a bug, Suggest an idea | Stays. Should change on Dayshade (planned, B-077). |
| Phone labels | Docs, Bug, Idea below 600 px; full names for screen readers | Full names only | Stays. Should change on Dayshade (planned, B-077). |
| Meta and social descriptions | Named the platform in the licence wording | Name the licence model | Fixed here: the tagline opens all three. Should change on Dayshade. |
| Hero | Icon, name, tagline, lead, three buttons, pills, app picture | The same order | Stays. Only the markup of the coming-soon note differs, and the pictures show each app. |
| Demo | ‘See it at work’, video with a caption; no link if the video cannot play | ‘See it on a real desktop’, text above the video, fallback link | Fixed here: fallback link added. Heading and caption stay, they describe each app. |
| App sections | Why, seven themes, features, story, explore | Why with a simulated desktop, four frames, features | Stays: each shows what its own app does. |
| Privacy section | ‘Everything stays on your Mac’ | None on the site; network use is one FAQ answer | Stays. Should change on Dayshade. |
| Settings pictures | ‘Make it yours’, two panes | The same | Stays. |
| Install layout | Download, Homebrew, build it yourself | The same three, inside one block per platform | Stays: a second platform block would add text beyond the coming-soon button. |
| Requirements block | ‘Minimum requirements’ list in the README and under `#requirements` | One line on the site, short list in the README | Stays. Should change on Dayshade (planned, B-074). |
| Copy buttons | All read as ‘Copy’ to screen readers | Each has its own spoken label | Fixed here. Dayshade's extra fallback for pages without HTTPS stays there: both sites are served over HTTPS. |
| Build note | Named the platform of the code | Has a sentence about the licence model per platform | Fixed here. Should change on Dayshade (planned, B-076). |
| Open source section | Began by naming one platform's version | Names which version has which licence model | Fixed here. Should change on Dayshade (planned, B-076; text below). |
| Documentation and brand links in that section | Both | Neither | Stays. Should change on Dayshade. |
| Footer links | GitHub, Documentation, bug, idea, licence | GitHub, bug, idea, Press kit, code licence, docs licence | Licence link fixed here. ‘Press kit’: in progress by B-036. Documentation link: should change on Dayshade (planned, B-077). |
| Sign in, Start free, signature | Present | The same | Stays. |
| ‘Listed on’ row | None | Four lists | Stays: the row appears only once a listing is live, and Agentshade has none yet (B-037). |
| `scroll-padding-top` | 88 px, so anchors land below the top bar | Not set | Stays. Should change on Dayshade. |
| Badges and pills: labels | Named the platform in two labels | ‘code’, ‘feedback’, ‘authorship’ | Fixed here in `tools/badges.swift`: the same labels as Dayshade (community model, B-067). |
| Badges and pills: docs licence | No pill | ‘docs CC BY-SA 4.0’ | Stays: Agentshade has no separate documentation licence. |
| Maker block | Button to design.coachsteff.live | Button to coachsteff.live | Stays: Steff chose this on 22 December 2026 (B-022). Should change on Dayshade, if the choice covers both. |
| Maker block on a 320 px phone | The longer button ran into the card's padding | Shorter label | Fixed here in `website/style.css`. |
| FAQ | In progress by B-035 | `#faq` | Nothing here. |
| How it was built | In progress by B-034 | `#how-it-was-built` | Nothing here. |
| Press kit | In progress by B-036 | `website/press/` | Nothing here. |
| Docs index | `docs/README.md`, grouped in two lists | No index | Stays. Should change on Dayshade (planned, B-072). |
| README Documentation list | ‘Documentation’ section and link under the demo | Technical material inside the README | Stays. Should change on Dayshade (planned, B-071 and B-072). |
| Link to the other app | README names Dayshade | README does not name Agentshade | Stays. Should change on Dayshade. |

## Licence wording to use on Dayshade

Agentshade's site now says only that the app is free software and which licence the code has. Proposed text for Dayshade, not applied there:

- Meta description, last sentence: ‘Free.’ Social descriptions: ‘A calm, branded desktop for every screen you share. Free wallpaper app for macOS.’
- Licence section, opening: ‘Dayshade is free software. The code is released under the GNU Affero General Public License, version 3 or later, and the documentation, this website and the images under Creative Commons Attribution-ShareAlike 4.0.’
- Build note: ‘For developers who want to read or change the code. You need:’
- Footer: ‘Code AGPL-3.0-or-later’
- FAQ: drop the question about the licence of the other platform.

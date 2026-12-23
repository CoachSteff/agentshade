# Product Hunt: the "new launch" form for Agentshade

Depends on the launch story in docs/launch/story.md: these texts wait until Steff approves it, and change if the story changes.

Made on 23 December 2026 (B-044). Nothing on Product Hunt was created, scheduled or submitted. Facts come from [PRODUCT.md](../../PRODUCT.md) and [listings.md](listings.md). The numbers in brackets point to [Sources](#sources).

**Launch:** Saturday 2 January 2027, 00:01 Pacific (09:01 Brussels).

## Open step: the film needs a YouTube link

Product Hunt takes images as files, but videos "by link" [1]. An mp4 cannot be uploaded. The film is not on YouTube or Loom yet, as far as this repository records, and nothing was uploaded for this file. Steff decides.

- **What Product Hunt accepts:** a YouTube link, on a video that allows "public sharing or embedding". It names Arcade, Loom and Supademo as alternatives if YouTube fails [2]. Its help pages give no maximum length, size or format for the video.
- **When:** at least a day before scheduling. A new YouTube video can take about 12 hours before Product Hunt accepts it [2].
- **File to upload:** `website/media/agentshade-demo.mp4` (43 s, 1920 x 1080, 60 fps, H.264 and AAC, 12.0 MB)
- **Captions to upload with it:** `website/media/agentshade-demo.en.srt`
- **Picture for the video:** `website/media/agentshade-demo-poster.jpg`
- **Then:** paste the full `https://www.youtube.com/watch?v=...` address here and in the form: _(no link yet)_

The film is optional on Product Hunt [1]. Without it, the five pictures below are enough to schedule.

## Copy and paste

### Name

10 characters, limit 40 [1]

```text
Agentshade
```

### Tagline

48 characters, limit 60 [1]

```text
An idle screen that shows your AI agents at work
```

### Description

495 characters, limit 500 [1]. Tokens only for Claude Code, Codex and Claude Agent SDK transcripts ([settings.md](../settings.md#on-the-overlay)); others show "No token data"

```text
For anyone who runs AI coding agents on a Mac and steps away while they work. Agentshade covers your screens with a slowly turning map of your sessions: the app each one runs in, the model it uses and what it is doing right now. Click a session for details, with tokens for Claude Code and Codex. It finds Claude Code, Codex, Cursor and others by itself, without hooks or plug-ins. It only reads, and what it reads stays on your Mac. Free and open source, for macOS 15 or later on Apple silicon.
```

### Links

Product Hunt asks for a direct link and no link shorteners [1]. Its help pages say nothing about tags such as `utm_source`.

| Where in the form | Link |
|---|---|
| Product link (first screen) | https://agentshade.coachsteff.live/?utm_source=producthunt&utm_medium=social&utm_campaign=agentshade-launch-2027-01 |
| Add links: GitHub | https://github.com/CoachSteff/agentshade |
| Add links: download | https://github.com/CoachSteff/agentshade/releases/latest/download/Agentshade.dmg |
| Company info: open source, repository | https://github.com/CoachSteff/agentshade |

### Launch tags (topics)

At most 3, at least 1 [1]. Names as Product Hunt lists them [6]:

1. Developer Tools
2. Artificial Intelligence
3. Mac

To swap one: Open Source or Menu Bar Apps.

### Pricing

**Free** (the choices are Free, Paid and Free options [1]). No promo code.

### Makers

Role: **I made this**. Makers: Steff adds herself.

## Pictures and film

All in `docs/launch/product-hunt/`. Sample agents and a made-up notes folder only.

**Logo (thumbnail):** `docs/launch/product-hunt/thumbnail.png`, 240 x 240 PNG, 49 KB. Asked: square, 240 x 240 recommended, JPG, PNG or GIF, up to 2 MB [1].

**Launch media, in this order.** Asked for images: 1270 x 760 recommended, at least 1, and 3 or more to stand out [1].

| Order | File | Shows |
|---|---|---|
| First | The film, as a YouTube link (open step above) | The whole story in 43 s |
| 01 | `docs/launch/product-hunt/01-agents-at-work.png` | The full idle screen, seven agents working, Deep Space theme |
| 02 | `docs/launch/product-hunt/02-what-each-agent-is-doing.png` | Close up: each session says what it is doing |
| 03 | `docs/launch/product-hunt/03-click-a-session.png` | One session selected, with its model and tokens |
| 04 | `docs/launch/product-hunt/04-names-in-runes.png` | Names in runes, so passers-by cannot read them |
| 05 | `docs/launch/product-hunt/05-northern-lights.png` | Another of the seven themes, Northern Lights |

Each picture is a 1270 x 760 PNG of 1.0 to 1.3 MB.

## Steff does on Product Hunt

- [ ] Story approved (`docs/launch/story.md`), and the texts above still match it
- [ ] Film on YouTube at least a day earlier, link pasted above (or decided: launch without the film)
- [ ] Sign in with your personal account (company accounts cannot post [3]; the account must be a week old [4]; yours dates from 8 December) and check that your e-mail address is verified [5]
- [ ] **Submit**, paste the product link, **Get started**
- [ ] Paste name, tagline and description
- [ ] Upload the logo; add the film by link, then pictures 01 to 05; check that the film comes first
- [ ] Add the links, pricing and the three launch tags
- [ ] Choose **I made this**
- [ ] Write the first comment yourself, in the First comment box. Facts only, no draft, are in your private notes (B-070, `docs/launch/private/`, not in Git)
- [ ] **Create draft** while anything is missing. When all is ready, **Schedule launch** for 2 January 2027. Product Hunt reviews scheduled launches and can remove incomplete ones [1]
- [ ] On GitHub, the repository's About description still reads the older line "An idle screen for your Mac that shows your AI agents at work": change it to the tagline above if you want them to match (a public change, yours to make)
- [ ] Waits for a deploy grant, not part of the form: the website (website/index.html:155) still says a panel shows "how many tokens a session has used" without saying this is only for Claude Code and Codex; narrow it the same way, then deploy
- [ ] Waits for a grant, not part of the form: listing texts already sent to directories and lists (docs/launch/listings.md:61, "the tokens it used") have the same wide wording; correct them only where a place lets you edit the entry
- [ ] Check the scheduled date. Launches go live at 12:01 AM Pacific [5]; the date can be at most 30 days ahead [1]

## How the pictures were made

With `build/Agentshade.app` from this repository (version 1.9.2), the made-up vault from [command-line.md](../command-line.md#the-websites-live-top-picture) and `CFFIXED_USER_HOME` set to an empty folder. All `--render` pictures use `--time 819564600`.

| Picture | Made with | Then |
|---|---|---|
| 01 | `--render --size 1294x776 --theme space --text readable --phase 40` | cropped to 1270 x 760 from (12, 3) |
| 02 | `--render --size 5080x3040 --theme space --text readable --phase 70` | 1784 x 1068 from (2156, 620), scaled to 1270 x 760 |
| 03 | `--explore --select session:demo-codex-invoice-service --theme ocean` | 1300 x 778 from (500, 234), scaled to 1270 x 760 |
| 04 | as 01, with `--theme lore --text runes --phase 55` | as 01 |
| 05 | as 01, with `--theme aurora --phase 70` | as 01 |
| Logo | `sips -z 240 240 Resources/icon-1024.png` | |

## Sources

Product Hunt's own help pages, all read 23 December 2026.

| | Page | Used for |
|---|---|---|
| 1 | [Build your product page](https://help.producthunt.com/en/articles/17834537-4-build-your-product-page) | Name 40, tagline 60, description 500 characters; logo 240 x 240, JPG, PNG or GIF, up to 2 MB; images 1270 x 760, at least 1, 3 or more to stand out; videos by link; up to 3 launch tags; pricing choices; direct link, no shorteners; roles; company info; draft, schedule up to 30 days ahead, review |
| 2 | [YouTube link troubleshooting](https://help.producthunt.com/en/articles/11869741-youtube-link-troubleshooting) | Sharing setting, 12-hour wait, alternatives to YouTube |
| 3 | [How to post a product](https://help.producthunt.com/en/articles/479557-how-to-post-a-product) | Personal account only |
| 4 | [How can I get access to post?](https://help.producthunt.com/en/articles/481909-how-can-i-get-access-to-post) | Account at least one week old |
| 5 | [Launch FAQ and myths](https://help.producthunt.com/en/articles/17734646-8-launch-faq-and-myths) | Verified e-mail address; live at 12:01 AM Pacific |
| 6 | Product Hunt's official API, `topics` query, read-only | Names of the launch tags |

Older guides elsewhere still give 260 characters for the description, 3 MB for the logo and two images as the minimum. The current help page above replaces them. The form itself decides.

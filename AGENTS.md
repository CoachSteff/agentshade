# AGENTS.md

Pointers only; the substance lives in the documents below.

- What the product is, for whom, and how it is doing: [PRODUCT.md](PRODUCT.md)
- What the app is, how to install and use it: [README.md](README.md)
- All documentation: [docs/README.md](docs/README.md)
- How the code fits together: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- What changed per version: [CHANGELOG.md](CHANGELOG.md)
- Build and install: `./build.sh` (add `install` to copy to ~/Applications and launch)
- Signed, notarized release build (DMG and zip): `./build.sh release`, [docs/building.md](docs/building.md) "Release build"
- Tests: `./test.sh`, described in [docs/building.md](docs/building.md)
- Website: `tools/deploy-website.sh` after every release and every change in `website/`
- Homebrew cask: `tools/update-cask.sh` after every release (`--check` compares the tap with the latest release)
- Launch numbers (stars, downloads, page views per day and per utm_source): `tools/launch-stats.sh`, saved in docs/launch/; tagged links per channel in [docs/launch/links.md](docs/launch/links.md)
- Badges and website pills: `swift tools/badges.swift` after a version bump or badge change; `./test.sh` checks them
- Press kit (`website/press/`): `tools/press-kit.sh` after `tools/badges.swift` or a change to the page, its pictures or the demo video; `./test.sh` checks it
- Visual checks without screen recording: `--render`, `--explore`, `--scan` and `-snapshotSettings`, in [docs/command-line.md](docs/command-line.md)
- Changes ship as releases: BACKLOG.md, CHANGELOG.md, the release skill.
- Brand, licence and what may be copied: [TRADEMARKS.md](TRADEMARKS.md), [CONTRIBUTING.md](CONTRIBUTING.md)

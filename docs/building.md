# Building

Agentshade is plain Swift and SwiftUI with no packages, compiled by `swiftc` from `build.sh`. There are no dependencies to download. How the code fits together is in [Architecture](ARCHITECTURE.md).

You need the Xcode command line tools (`xcode-select --install`) and a Mac that meets the [requirements](../README.md#minimum-requirements).

## Build and install

```bash
git clone https://github.com/CoachSteff/agentshade.git
cd agentshade && ./build.sh install
```

`./build.sh` compiles the app into `build/Agentshade.app` and signs it ad hoc, so it needs no credentials. With `install` it also copies the app to `~/Applications` and starts it.

The version number lives in `build.sh`.

## Tests

```bash
./test.sh
```

This compiles `Sources/*.swift` (except `main.swift`) together with `Tests/*.swift` into `build/AgentshadeTests` and runs it, using only `swiftc`. It also checks the [badges](#badges) and the [press kit](#press-kit), and exits non-zero when any check fails.

Each `Tests/<Area>Tests.swift` holds one function that calls `check`, listed in `Tests/main.swift`. The transcript tests write small synthetic JSONL files into a temporary folder and point `TranscriptScanner(root:)` at it. They never touch your home folder, user defaults or notes.

For checks by eye, see the [command line](command-line.md).

## Release build

`./build.sh release` makes a signed and notarized build with a Developer ID you supply. It needs two values:

| Variable | Value |
|---|---|
| `AGENTSHADE_SIGN_IDENTITY` | The name of your Developer ID Application identity, as `security find-identity -v -p codesigning` lists it |
| `AGENTSHADE_NOTARY_PROFILE` | The name of a notarytool profile in your keychain |

Set them in the environment, or in a file `.release.env` in the repository root. Git ignores that file, and the environment wins over it:

```bash
AGENTSHADE_SIGN_IDENTITY="<your signing identity>"
AGENTSHADE_NOTARY_PROFILE="<your profile name>"
```

Without both, the release build stops before it compiles anything. You make a notarytool profile once, from an App Store Connect API key:

```bash
xcrun notarytool store-credentials <profile name> --key <AuthKey.p8> --key-id <key id> --issuer <issuer id>
```

**What it does.** It signs the app with the hardened runtime and a secure timestamp, has Apple notarize it, and staples the ticket. It stops at the first step that fails. Add `install` to install that copy too. The result is three files:

- `build/Agentshade.dmg`: the app and an Applications shortcut, itself signed, notarized and stapled
- `build/Agentshade-<version>.dmg`: the same image
- `build/Agentshade-<version>.zip`

**Entitlements.** `Resources/Agentshade.entitlements` grants the hardened runtime access to the calendar, so the meeting check can ask for it. The microphone and camera checks only read whether a device is in use and need no entitlement.

**To check a result.** Both `spctl` commands should say `source=Notarized Developer ID`, and `stapler` should pass on both files:

```bash
spctl --assess --type execute -vv build/Agentshade.app
spctl --assess --type open --context context:primary-signature -vv build/Agentshade.dmg
xcrun stapler validate build/Agentshade.app
xcrun stapler validate build/Agentshade.dmg
```

**When publishing**, attach these to the GitHub release:

- `Agentshade.dmg`, under exactly that name. The download links in the README and on the website, `releases/latest/download/Agentshade.dmg`, depend on it.
- `Agentshade-<version>.dmg`. The Homebrew cask downloads it.

## Homebrew cask

After publishing, run `tools/update-cask.sh`. It takes the version from `build.sh`, checksums that release's versioned DMG, and commits and pushes the new version and sha256 to the cask in [CoachSteff/homebrew-tap](https://github.com/CoachSteff/homebrew-tap). It works in a local clone, by default `~/Developer/homebrew-tap`, or the folder in `AGENTSHADE_TAP_DIR`.

`tools/update-cask.sh --check` only compares the cask on GitHub with the latest release, and exits 1 on a mismatch.

## Website

`website/` is the static one-page site at [agentshade.coachsteff.live](https://agentshade.coachsteff.live): plain HTML, CSS and a little JavaScript, with no build step and no third-party scripts or fonts. Its pictures come from the app itself: `--render` and `--explore` with sample agents and a made-up vault, and `-snapshotSettings … -snapshotScale 2` in light and dark. The [recipes](command-line.md#recipes) have the details.

Run `tools/deploy-website.sh` after every release and every change in `website/`. It publishes the site, then checks that the live site matches `website/`, shows the version in `build.sh` and has the download link. `tools/deploy-website.sh --check` only checks.

## Badges

The badges at the top of the README and the pills on the website come from one list in `tools/badges.swift`. The release pill, and the version on the press page, come from `build.sh`. After changing either, run:

```bash
swift tools/badges.swift
```

`./test.sh` fails while they are out of step.

## Press kit

`website/press/` offers the icon, five screenshots, the demo video and the facts, one by one and as a zip. The zip is built from the page itself. After a version bump, or a change to the page, its pictures or the demo video, run:

```bash
swift tools/badges.swift && tools/press-kit.sh
```

The same input always gives the same zip. `./test.sh` fails while the zip or the version is out of date. How the screenshots are made is in the [recipes](command-line.md#the-press-kits-screenshots).

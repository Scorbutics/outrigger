# Outrigger

An outrigger is the float beside a canoe that keeps it steady. This one sits beside SwiftUI: what an iOS app needs around it to
compile, open and draw on Linux.

- **`Sources/Device`**: the Apple frameworks beside SwiftUI (UIKit, StoreKit, MapKit, Core Data…), a Linux module each, named as the framework. Most
  declarations are generated and answer an empty value; what apps lean on is written by hand.
- **`Sources/SwiftUI`, `MotuCombine`, `Observation`**: the modules an app imports, on [OpenSwiftUI](https://github.com/Scorbutics/OpenSwiftUI) (its `linux/text` branch).
- **`Sources/MotuRenderer`, `MotuRaster`, `MotuSkia`**: a headless phone: it lays out, draws (its own rasteriser or Skia), takes taps and answers over a WebSocket.
- **`stubs`**: the generator of the frameworks (`generate.mjs`), what it keeps of each (`<Framework>.json`), and its Swift side (`stubs/tool`).
- **`apps`**: what makes an unmodified iOS app build here: its Xcode project and packages read, its source rewritten where Linux's Swift has no Objective-C,
  its packages' macros compiled. A package's macros are its own code and run inside the compiler: with no network, but otherwise as any build does.
- **`Standins`**: other people's libraries that have no Linux build (Firebase, Sentry…), by the names apps call: they compile and do nothing. `Standins/WishApp` is
  one example app's.

It came out of [motu](https://github.com/Scorbutics/motu), with its history. motu mounts it at `swift/linux-renderer` (a git submodule; that folder's name is
the package's). A path in a comment here that begins with `packages/`, or `docs/proposals/`, is motu's.

## Build and test

```bash
source engine-env.sh
```

```bash
swift test
```

`MOTU_OPENSWIFTUI` names a checkout of the engine to build against; `MOTU_SKIA`, a Skia build (`fetch-skia.sh` gets one). Scripts: `node --test *.test.mjs`.

## Beside iOS

What is drawn here is judged by what iOS draws, never by eye alone:

- **`oracle`**: the same views in the iOS Simulator (GitHub's Macs, a pinned iOS) and here, compared in four steps: it renders, its parts, its places, its pixels.
  `oracle/bundle.json` names the capture everything is scored against; `oracle/local.sh` records and scores it on this machine.
- **`examples`**: what they draw: the API cases and probes (`ios-samples`), and three apps. Those of `oracle/coverage/held-out.json` are never looked at by a fix: counts only.
- **`oracle/apps`**: real apps, unmodified: which compile (`survey.mjs`), built and tapped through (`launch.mjs`), and their screens on iOS (`record/`). What came of it is in
  [`docs/ios-app-survey.md`](docs/ios-app-survey.md).
- **Workflows**: `ios-oracle` (a capture, on the branch `ios-oracle` or by hand), `ios-engine` (the score), `ios-apps` (apps' screens), `ios-metrics`, `ios-interfaces`. Runs before
  2027 are [motu's](https://github.com/Scorbutics/motu/actions), and so are the captures' releases.

The sample projects are opened through motu's command line: `oracle/motu.sh` puts motu at `./motu` (the checkout around this one, or a pinned commit).

## Where the code comes from

No Apple code, header, font or picture is here, and none may be added. The generated frameworks declare what Apple's public interfaces declare, read from
the SDK on a Mac and never kept; the bodies are our own. Behaviour is matched by running the real thing and by its documentation, never by taking it apart.
Licence: MIT (`LICENSE`); what comes from others is in `THIRD_PARTY_NOTICES.md`.

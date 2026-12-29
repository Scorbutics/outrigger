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

It came out of [motu](https://github.com/Scorbutics/motu), with its history. motu mounts it at `swift/linux-renderer` (a git submodule; the folder's name is
the package's identity) and keeps what judges it: the iOS captures, their comparison, and the surveys of real apps. A path in a comment here that begins
with `oracle/`, `examples/`, `packages/` or `docs/` is motu's.

## Build and test

```bash
source engine-env.sh
```

```bash
swift test
```

`MOTU_OPENSWIFTUI` names a checkout of the engine to build against; `MOTU_SKIA`, a Skia build (`fetch-skia.sh` gets one). Scripts: `node --test *.test.mjs`.

## Where the code comes from

No Apple code, header, font or picture is here, and none may be added. The generated frameworks declare what Apple's public interfaces declare, read from
the SDK on a Mac and never kept; the bodies are our own. Behaviour is matched by running the real thing and by its documentation, never by taking it apart.
Licence: MIT (`LICENSE`); what comes from others is in `THIRD_PARTY_NOTICES.md`.

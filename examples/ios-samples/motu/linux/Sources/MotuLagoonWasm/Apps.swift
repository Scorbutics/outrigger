import MotuRenderer
import PageApps
#if !LAID_OUT_ONLY
import Game2048
import HelloWorld
@testable import struct Skailer.SkailerApp
import TimingCurves
@testable import struct Wiggles.Wiggles_iOSApp

/// The samples this module runs, by the names the lagoon's screens launch (motu's examples/ios-apps/motu/src/screens/screens.ts).
@MainActor let apps: [String: MotuIsland] = [
    "Wiggles.Wiggles_iOSApp": MotuIsland(app: { Wiggles_iOSApp() }),
    "Skailer.SkailerApp": MotuIsland(app: { SkailerApp() }),
    "Game2048.Game": MotuIsland(app: { Game() }),
    "TimingCurves.TimingCurves": MotuIsland(app: { TimingCurves() }),
    "HelloWorld.HelloWorld": MotuIsland(app: { HelloWorld() }),
]
#else
/// Only the apps laid out for the page (MOTU_PAGE_APPS=only).
@MainActor let apps: [String: MotuIsland] = [:]
#endif

@_expose(wasm, "motu_start")
@_cdecl("motu_start")
public func motuStart() { BrowserLagoon.start(registry: MainActor.assumeIsolated { apps.merging(pageApps) { own, _ in own } }) }

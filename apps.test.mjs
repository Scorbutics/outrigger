// What a package's manifest says, read as text, and what an app's Swift becomes: the cases real libraries showed.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { manifest, sources } from './apps/packages.mjs';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { infoPlist } from './apps/bundle.mjs';
import { intentClasses } from './apps/intents.mjs';
import { startedApp } from './apps/units.mjs';
import { linuxSource, moduleSources } from './apps/sources.mjs';

const said = (body) => manifest(`// swift-tools-version: 6.1\nimport PackageDescription\n${body}`);
const urls = (m) => m.packages.map((p) => p.url);

test('what holds where an environment variable is not set is read, and its else is not (swift-nio)', () => {
  assert.deepEqual(urls(said('if Context.environment["LOCAL"] == nil {\n  package.dependencies += [.package(url: "https://a/b", from: "1.0.0")]\n} else {\n  package.dependencies += [.package(url: "https://c/d", from: "1.0.0")]\n}\n')), ['https://a/b']);
  assert.deepEqual(urls(said('if Context.environment["LOCAL"] != nil {\n  package.dependencies += [.package(url: "https://a/b", from: "1.0.0")]\n} else {\n  package.dependencies += [.package(url: "https://c/d", from: "1.0.0")]\n}\n')), ['https://c/d']);
});

test('a variable asked once and kept by a name is not set either (SwiftTerm)', () => {
  const m = said('let check = Context.environment["CHECK"] == "1"\nlet package = Package(name: "T", targets: [.target(name: "T", swiftSettings: [.define("A")] + (check ? [.define("B")] : [.define("C")]))])\nif check {\n  package.targets += [.target(name: "Checked")]\n}\n');
  assert.deepEqual(m.targets.map((t) => t.name), ['T']);
  assert.deepEqual(m.targets[0].defines.filter((d) => d === 'B'), []);
});

test('what a trait asks for is asked where the trait is on', () => {
  const m = said('let package = Package(name: "T", traits: [.default(enabledTraits: ["On"])], targets: [.target(name: "T", swiftSettings: [.define("A", .when(traits: ["On"])), .define("B", .when(traits: ["Off"])), .enableExperimentalFeature("Embedded", .when(traits: ["Off"]))])])');
  assert.deepEqual(m.targets[0].defines, ['A']);
  assert.ok(!m.targets[0].features.some((f) => /Embedded/.test(f)));
});

test('traits chosen by an expression are those of its list (swift-navigation)', () => {
  assert.deepEqual(said('package.traits.insert(.default(enabledTraits: Set(all ? package.traits.map(\\.name) : ["CasePaths", "Perception"])))').traits, ['CasePaths', 'Perception']);
});

test('a target made by a function of the manifest is a target (RxSwift)', () => {
  assert.deepEqual(said('let package = Package(name: "R", targets: [.rxTarget(name: "RxSwift", dependencies: []), .testTarget(name: "RxTests")])').targets.map((t) => t.name), ['RxSwift']);
});

test("a function of the standard library's newer types is Linux's too (swift-http-types)", () => {
  const text = '@available(iOS 26.0, *)\nstatic func check(_ bytes: borrowing Span<UInt8>) -> Bool { true }\n@available(iOS 26.0, *)\nfunc glass() {}\n';
  const { text: out } = linuxSource(text); assert.match(out, /func check/); assert.doesNotMatch(out, /func glass/);
});

const folded = (...files) => moduleSources(files.map((t, i) => [`${i}.swift`, t])).map(([, t]) => t);

test("an extension stays one where only a class of its own overrides, with its attributes (CombineExt)", () => {
  const [a] = folded('public class Relay {\n}\n@available(iOS 13.0, *)\nextension Relay {\n  class Sink: Base {\n    override func receive() {}\n  }\n}\n');
  assert.match(a, /@available\(iOS 13\.0, \*\)\nextension Relay \{\n  class Sink/);
});

test('an extension that goes into its class leaves no attribute behind', () => {
  const [a] = folded('class Relay: Base {\n}\n@available(iOS 13.0, *)\nextension Relay {\n  override func receive() {}\n}\n');
  assert.doesNotMatch(a, /@available/); assert.equal(a.match(/override func receive/g).length, 1); assert.ok(a.indexOf('receive') < a.lastIndexOf('}'));
});

test("what a class overrides of its superclass's extension is the superclass's own (Charts)", () => {
  const [a, b] = folded('open class Data {\n  open func other() {}\n}\nextension Data//: RangeReplaceableCollection\n{\n  public func append(_ x: Int) {}\n}\n', 'class Combined: Data {\n  public override func append(_ x: Int) {}\n}\n');
  assert.doesNotMatch(a, /extension Data/); assert.match(a, /func append/); assert.match(b, /override func append/);
});

test('macros that differ only by @MainActor are one in Swift 5 (swift-dependencies)', () => {
  const one = (a, t) => `@freestanding(declaration)\npublic macro Check(_: ${a}() -> Void) =\n  #externalMacro(\n    module: "M", type: "${t}"\n  )\n`;
  const { text: a } = linuxSource(one("", "A") + one("@MainActor ", "B") + 'public macro Other(_: () -> Void) = #externalMacro(module: "M", type: "C")\n');
  assert.equal(a.match(/macro Check/g).length, 1); assert.equal(a.match(/@freestanding/g).length, 1); assert.match(a, /macro Other/);
});

test("an answer's JSON is made something to compare, as Objective-C's is (Apollo)", () => {
  assert.match(linuxSource('return try JSONSerialization.jsonObject(with: data, options: []) as! AnyHashable').text, /return try motuHashableJSON\(JSONSerialization\.jsonObject\(with: data, options: \[\]\)\)/);
});

test('a fetched results controller is cast to one of another result type (Objective-C erases it)', () => {
  assert.match(linuxSource('mine = controller as? NSFetchedResultsController<NSManagedObject>').text, /mine = controller ~\?> NSFetchedResultsController<NSManagedObject>\.self$/);
});

test("a framework's part for SwiftUI is the framework's, and SwiftNIO's Linux is not Network.framework's", () => {
  assert.equal(linuxSource('import SwiftUI\n@preconcurrency import _MapKit_SwiftUI\n').text.trim(), 'import SwiftUI\n@preconcurrency import MapKit');
  assert.match(linuxSource('#if canImport(Network)\nimport Network\nimport NIOCore\n#endif').text, /#if false/);
  assert.match(linuxSource('#if canImport(Network)\nimport Network\n#endif').text, /#if canImport\(Network\)/);
});

test("a custom intent's handler has its protocol, its response and what its parameters are resolved to", () => {
  const dir = mkdtempSync(join(tmpdir(), 'intents-')), file = join(dir, 'A.intentdefinition'), p = (k, v) => `<key>${k}</key>${v}`, s = (v) => `<string>${v}</string>`, l = (...v) => `<array>${v.map((x) => `<dict>${x}</dict>`).join('')}</array>`;
  writeFileSync(file, `<plist version="1.0"><dict>${p('INIntents', l(p('INIntentName', s('Order')) + p('INIntentParameters', l(p('INIntentParameterName', s('soup')) + p('INIntentParameterType', s('String')) + p('INIntentParameterUnsupportedReasons', l(p('INIntentParameterUnsupportedReasonCode', s('soldOut'))))))
    + p('INIntentResponse', `<dict>${p('INIntentResponseCodes', l(p('INIntentResponseCodeName', s('failure')) + p('INIntentResponseCodeFormatString', s('No ${what}')), p('INIntentResponseCodeName', s('closed'))))}${p('INIntentResponseParameters', l(p('INIntentResponseParameterName', s('what')) + p('INIntentResponseParameterType', s('String'))))}</dict>`)))}</dict></plist>`);
  const text = intentClasses(file); rmSync(dir, { recursive: true });
  for (const said of [/protocol OrderIntentHandling: NSObjectProtocol/, /func resolveSoup\(for intent: OrderIntent\) async -> OrderSoupResolutionResult/, /class OrderSoupResolutionResult: INStringResolutionResult/, /case closed = 100/, /static func failure\(what: String\) -> OrderIntentResponse/]) assert.match(text, said);
});

test("GameplayKit comes with GameKit, and an Expression over SQLite.swift is SQLite's", () => {
  assert.match(linuxSource('import GameKit\nlet s = GKRandomSource()').text, /import GameKit; import GameplayKit/);
  assert.doesNotMatch(linuxSource('import GameKit\nlet s = GKLocalPlayer.local').text, /GameplayKit/);
  assert.match(linuxSource('import SQLite\nlet a = Expression<String>("a")').text, /= SQLite\.Expression<String>/);
});

test("a package's one target may keep its files in folders of Sources", () => {
  const dir = mkdtempSync(join(tmpdir(), 'package-')); mkdirSync(join(dir, 'Sources/Domain'), { recursive: true }); writeFileSync(join(dir, 'Sources/Domain/A.swift'), '');
  const [t] = said('let package = Package(name: "Data", targets: [.target(name: "Data", dependencies: []), .testTarget(name: "DataTests")])').targets;
  assert.equal(sources(dir, t).files?.length, 1); rmSync(dir, { recursive: true });
});

test('what a constant of the manifest switches off is not said', () => {
  const of = (on) => said(`let native = ${on}\nvar own: [SwiftSetting] = []\nif native {\n  own += [\n    .define("NATIVE"),\n  ]\n}\nlet package = Package(name: "P", targets: [.target(name: "A", swiftSettings: own)])`).targets[0].defines;
  assert.deepEqual(of('false'), []);
  assert.deepEqual(of('true'), ['NATIVE']);
});

test('what one target sets is not another\'s (TelemetryDeck, whose tests alone are on the main actor)', () => {
  const m = said('let package = Package(name: "T", targets: [.target(name: "T", swiftSettings: [.define("A"), .defaultIsolation(nil)]), .testTarget(name: "TTests", swiftSettings: [.define("B"), .defaultIsolation(MainActor.self)])])');
  const t = m.targets.find((x) => x.name === 'T');
  assert.deepEqual(t.defines, ['A']);
  assert.ok(!t.features.some((f) => f.includes('MainActor')));
});

test('an app that a main of its own starts is found (LeetTracker)', () => {
  const dir = mkdtempSync(join(tmpdir(), 'started-'));
  const file = (name, text) => { writeFileSync(join(dir, name), text); return join(dir, name); };
  try {
    const own = file('Main.swift', '@main\nenum AppMain {\n    static func main() { if quiet { exit(0) } else { MyApp.main() } }\n}\n');
    assert.equal(startedApp([file('MyApp.swift', 'struct MyApp: App { var body: some Scene { WindowGroup { Text("") } } }'), own]), 'MyApp');
    assert.equal(startedApp([own]), null);
  } finally { rmSync(dir, { recursive: true, force: true }); }
});

test('the keys the build settings say are in the Info.plist Xcode makes (AfricaWildLife is dark)', () => {
  const said = { GENERATE_INFOPLIST_FILE: 'YES', INFOPLIST_KEY_UIUserInterfaceStyle: 'Dark', INFOPLIST_KEY_UIRequiresFullScreen: 'NO', INFOPLIST_KEY_UISupportedInterfaceOrientations: 'A B', INFOPLIST_KEY_UILaunchScreen_Generation: 'YES' };
  const plist = (more) => { const s = { ...said, ...more }; return infoPlist({ setting: (k) => s[k], keys: Object.keys(s) }, 'App'); };
  assert.match(plist(), /<key>UIUserInterfaceStyle<\/key><string>Dark<\/string><key>UIRequiresFullScreen<\/key><false\/><key>UISupportedInterfaceOrientations<\/key><array><string>A<\/string><string>B<\/string><\/array>/);
  assert.doesNotMatch(plist(), /Generation/);
  assert.doesNotMatch(plist({ GENERATE_INFOPLIST_FILE: 'NO' }), /UIUserInterfaceStyle/);
});

test('a preview ends where its braces do, not where a comment or a text of it says (SwiftUI-Professional-Network)', () => {
  const source = '#Preview {\n  // :} {\n  Page(title: "}{{")\n}\nstruct After {}\n/* #Preview {\n*/\nlet kept = "#Preview {"\n';
  const made = linuxSource(source).text;
  assert.match(made, /struct After \{\}/);
  assert.match(made, /let kept = "#Preview \{"/);
  assert.doesNotMatch(made, /Page\(/);
});

// What a package's manifest says, read as text, and what an app's Swift becomes: the cases real libraries showed.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { manifest } from './apps/packages.mjs';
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

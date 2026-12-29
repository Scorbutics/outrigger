// What Xcode generates of an app's catalogs, and what is written for it here (apps/units.mjs).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { assetSymbols, stringSymbols } from './apps/units.mjs';

test('a colour of the catalog keeps the name only UIKit has taken', (t) => {
  const dir = mkdtempSync(join(tmpdir(), 'symbols-')); t.after(() => rmSync(dir, { recursive: true }));
  for (const n of ['LightGray', 'Red', 'Mint']) { mkdirSync(join(dir, `${n}.colorset`)); writeFileSync(join(dir, `${n}.colorset/Contents.json`), '{}'); }
  const out = assetSymbols([dir], 'Bundle.main', true), of = (head) => out.split(`extension ${head} {`)[1].split('\n}')[0];
  assert.match(of('Color'), /static var lightGray: Color/); assert.doesNotMatch(of('Color'), /\b(red|mint)\b/);
  assert.doesNotMatch(of('UIColor'), /\b(lightGray|red)\b/); assert.match(of('UIColor'), /static var mint: UIColor/);
});

test('a key the catalog was given by hand is a resource by name, or a function of what it holds', (t) => {
  const dir = mkdtempSync(join(tmpdir(), 'symbols-')); t.after(() => rmSync(dir, { recursive: true }));
  const strings = (value, extractionState = 'manual') => ({ extractionState, localizations: { en: { stringUnit: { value } } } });
  writeFileSync(join(dir, 'Localizable.xcstrings'), JSON.stringify({ sourceLanguage: 'en', strings: {
    'app.menu.settings': strings('Settings'), 'AddFavorites': strings('Add to "favorites"'), 'left': strings('%lld of %@'), 'unused': strings('x'), 'found': strings('x', 'extracted_with_value') } }));
  writeFileSync(join(dir, 'Web.xcstrings'), JSON.stringify({ sourceLanguage: 'en', strings: { 'Open %@ in App': strings('Open %@ in App') } }));
  const out = stringSymbols([join(dir, 'Localizable.xcstrings'), join(dir, 'Web.xcstrings')], '.main', ['Text(.appMenuSettings); Text(.addFavorites); Text(.left(3, "x")); Text(.found); Text(.Web.openInApp("a"))']);
  assert.match(out, /static var appMenuSettings: LocalizedStringResource \{ LocalizedStringResource\("app.menu.settings", defaultValue: "Settings"/);
  assert.match(out, /static var addFavorites: .*defaultValue: "Add to \\"favorites\\""/);
  assert.match(out, /static func left\(_ arg1: Int, _ arg2: String\).*"\\\(arg1\) of \\\(arg2\)"/);
  assert.match(out, /enum Web \{\n\s+static func openInApp\(_ arg1: String\)/);
  assert.doesNotMatch(out, /unused|found/);
});

// What Xcode makes of an app's Info.plist and string catalogs when it builds the bundle.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const xml = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

/** Info.plist with the build settings put in, and the keys Xcode generates when the project asks. */
export function infoPlist({ file, setting, keys = [] }, name) {
  const known = { PRODUCT_NAME: name, TARGET_NAME: name, EXECUTABLE_NAME: name, DEVELOPMENT_LANGUAGE: 'en', PRODUCT_BUNDLE_PACKAGE_TYPE: 'APPL', PRODUCT_MODULE_NAME: name.replace(/\W/g, '_') };
  const value = (k, depth = 0) => {
    const own = setting(k), v = own === undefined || own === '$(TARGET_NAME)' ? known[k] ?? '' : own;
    return depth > 5 ? '' : fill(Array.isArray(v) ? v.join(' ') : String(v), depth + 1);
  };
  // `$(NAME)`, and `$(NAME:rfc1034identifier)`.
  const fill = (s, depth = 0) => s.replace(/\$[({](\w+)(?::(\w+))?[)}]/g, (_, k, how) => (how === 'rfc1034identifier' ? value(k, depth).replace(/[^\w.-]/g, '-') : value(k, depth)));
  let text = file && existsSync(file) ? fill(readFileSync(file, 'utf8').replace(/<!--[\s\S]*?-->/g, '')) : '<plist version="1.0"><dict></dict></plist>';
  text = text.replace(/<dict\s*\/>/, '<dict></dict>');
  const wanted = { CFBundleIdentifier: value('PRODUCT_BUNDLE_IDENTIFIER'), CFBundleName: value('PRODUCT_NAME'), CFBundleDisplayName: setting('INFOPLIST_KEY_CFBundleDisplayName') && value('INFOPLIST_KEY_CFBundleDisplayName'),
    CFBundleShortVersionString: value('MARKETING_VERSION') || '1.0', CFBundleVersion: value('CURRENT_PROJECT_VERSION') || '1', CFBundleDevelopmentRegion: 'en', CFBundlePackageType: 'APPL', CFBundleExecutable: 'AppsHost',
    NSAccentColorName: setting('ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME') && value('ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME') };
  // The keys the build settings say (`INFOPLIST_KEY_UIUserInterfaceStyle`), in the plist Xcode makes; those it makes one of its own of (`…_Generation`) and another device's aside.
  if (setting('GENERATE_INFOPLIST_FILE') === 'YES') for (const k of keys) { const [, key] = /^INFOPLIST_KEY_([A-Za-z]+)$/.exec(k) ?? []; if (key) wanted[key] ??= value(k); }
  // (The phone's ways up of an app for both: `UISupportedInterfaceOrientations~iphone`.)
  if (setting('GENERATE_INFOPLIST_FILE') === 'YES' && setting('INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone')) wanted['UISupportedInterfaceOrientations~iphone'] ??= value('INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone');
  const lists = new Set(['UISupportedInterfaceOrientations', 'UISupportedInterfaceOrientations~iphone', 'UIRequiredDeviceCapabilities']);
  const written = (v, k) => (lists.has(k) ? `<array>${v.split(/\s+/).map((s) => `<string>${xml(s)}</string>`).join('')}</array>` : v === 'YES' || v === 'NO' ? `<${v === 'YES'}/>` : `<string>${xml(v)}</string>`);
  const missing = Object.entries(wanted).filter(([k, v]) => v && !text.includes(`<key>${k}</key>`)).map(([k, v]) => `<key>${k}</key>${written(v, k)}`).join('');
  const end = text.lastIndexOf('</dict>');
  // The process is the host's, whatever the app's own name.
  return (text.slice(0, end) + missing + text.slice(end)).replace(/(<key>CFBundleExecutable<\/key>\s*<string>)[^<]*/, '$1AppsHost');
}

/** String catalogs compiled into <language>.lproj/<table>.strings, the first catalog's entries first. A plural's
 *  or a device's variation is its `other`. */
export function compileCatalogs(catalogs, bundle) {
  const tables = new Map(); // "lang/table" → Map key → value
  const other = (n) => { while (n && !n.stringUnit) { const v = Object.values(n.variations ?? {})[0]; n = v?.other ?? v?.iphone ?? Object.values(v ?? {})[0]; } return n?.stringUnit?.value; };
  for (const { file, table } of catalogs) {
    const { strings } = JSON.parse(readFileSync(file, 'utf8'));
    for (const [key, entry] of Object.entries(strings)) for (const [lang, l] of Object.entries(entry.localizations ?? {})) {
      const v = other(l); if (v === undefined) continue;
      const id = `${lang}/${table}`; if (!tables.has(id)) tables.set(id, new Map());
      if (!tables.get(id).has(key)) tables.get(id).set(key, v);
    }
  }
  const quoted = (s) => `"${s.replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\n/g, '\\n')}"`;
  for (const [id, entries] of tables) {
    const [lang, table] = id.split('/'), dir = join(bundle, `${lang}.lproj`), to = join(dir, `${table}.strings`); mkdirSync(dir, { recursive: true });
    writeFileSync(to, (existsSync(to) ? readFileSync(to, 'utf8') + '\n' : '') + [...entries].map(([k, v]) => `${quoted(k)} = ${quoted(v)};`).join('\n') + '\n');
  }
}

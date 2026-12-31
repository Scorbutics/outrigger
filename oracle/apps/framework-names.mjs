// node framework-names.mjs <dir with sdk-interfaces/ and sdk-frameworks/>: writes framework-names.json,
// the NAMES each Apple framework declares publicly on the pinned SDK, and nothing else of its interface
// (Apple's files are a workflow run's artifacts, ios-interfaces.yml: never committed nor published).
// survey.mjs says by them which framework an app misses.
import { readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const from = process.argv[2];
if (!from) { console.error('usage: node framework-names.mjs <capture dir>'); process.exit(2); }
const names = {};
for (const dir of ['sdk-interfaces', 'sdk-frameworks']) for (const f of readdirSync(join(from, dir))) {
  const m = /^(\w+)\.(swiftinterface|synthesized\.swift)$/.exec(f); if (!m) continue;
  const found = names[m[1] === 'SwiftUICore' ? 'SwiftUI' : m[1]] ??= new Set();
  for (const d of readFileSync(join(from, dir, f), 'utf8').matchAll(/\b(?:class|struct|enum|protocol|typealias|func|var|let|case|actor|macro|associatedtype)\s+`?(\w+)/g)) found.add(d[1]);
}
const out = join(dirname(fileURLToPath(import.meta.url)), 'framework-names.json');
writeFileSync(out, `{"about": "The names each Apple framework declares publicly on the pinned SDK. Written by framework-names.mjs.",\n"names": {\n${Object.entries(names).map(([m, d]) => `${JSON.stringify(m)}: ${JSON.stringify([...d].join(' '))}`).join(',\n')}\n}}\n`);

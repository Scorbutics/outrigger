#!/usr/bin/env bash
# motu, which the comparison runs with: its command line declares, opens and records the sample projects' states, and its
# Swift side is the lagoon host on iOS. Puts it at ./motu (not committed) and links the sample projects' packages.
#
#   oracle/motu.sh            ./motu: the checkout this is a submodule of, when it is one; else motu at the pin below
#   MOTU_CHECKOUT=<dir>       … or that checkout (installed and built already: pnpm install, scripts/build-packages.mjs)
#
# Idempotent. Needs node 22, corepack and git for a fetched one.
set -euo pipefail
pin=535ae956fbbce2040f5780c0a4940254415fbcbf
repo="$(cd "$(dirname "$0")/.." && pwd -P)"
at="$repo/motu"
above="$(cd "$repo/../.." && pwd -P)"
if [ -n "${MOTU_CHECKOUT:-}" ]; then
  ln -sfn "$(cd "$MOTU_CHECKOUT" && pwd -P)" "$at"
elif [ -f "$above/packages/cli/src/cli.mjs" ]; then
  ln -sfn ../.. "$at"
elif [ "$(git -C "$at" rev-parse HEAD 2>/dev/null || true)" != "$pin" ] || [ ! -e "$at/.built" ]; then
  [ -d "$at" ] || git init -q "$at"
  git -C "$at" fetch -q --depth 1 https://github.com/Scorbutics/motu.git "$pin"
  git -C "$at" -c advice.detachedHead=false checkout -q --force FETCH_HEAD
  (cd "$at" && corepack enable && pnpm install --frozen-lockfile && node scripts/build-packages.mjs) >&2
  touch "$at/.built"
fi
# What the projects' package.json name, from motu's own packages: no install and no lock of their own.
for project in "$repo"/examples/*/motu; do
  mkdir -p "$project/node_modules/@motujs"
  for package in core native-islands react runtime; do ln -sfn "../../../../../motu/packages/$package" "$project/node_modules/@motujs/$package"; done
  for package in react react-dom; do
    found="$(cd "$at/packages/react" && node -p "require('path').dirname(require.resolve('$package/package.json'))")"
    ln -sfn "$found" "$project/node_modules/$package"
  done
done
echo "motu: $(git -C "$at/." rev-parse --short HEAD) at $(cd "$at" && pwd -P)" >&2

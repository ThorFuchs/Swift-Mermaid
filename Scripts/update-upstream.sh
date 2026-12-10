#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Replaces the bundled mermaid with an exact npm version and regenerates the licence inventory.
# Policy (chat-library ADR-0016): adopt a version only after it has been public for two weeks.
#   Scripts/update-upstream.sh <version>   pin a new version, update the lockfile, bundle and notices
#   Scripts/update-upstream.sh --notices   regenerate the notices from the committed lockfile
# The npm lockfile in Scripts/upstream pins mermaid by registry integrity; `npm ci` verifies it.
# Licenses/THIRD-PARTY.md and Licenses/third-party.json are generated from the source map
# in that verified package (see Scripts/generate-third-party-notices.py).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM="$ROOT/Scripts/upstream"
DEST="$ROOT/Sources/Mermaid/Resources/mermaid"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
NPM_FLAGS=(--ignore-scripts --no-audit --no-fund)

if [[ "${1:-}" == "--notices" ]]; then
  cp "$UPSTREAM/package.json" "$UPSTREAM/package-lock.json" "$WORK/"
  VERSION="$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["packages"]["node_modules/mermaid"]["version"])' "$WORK/package-lock.json")"
else
  VERSION="${1:?usage: Scripts/update-upstream.sh <version> | --notices}"
  [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Use an exact stable version (for example 12.2.0)" >&2; exit 1; }
  PUBLISHED="$(npm view "mermaid" time --json | python3 -I -c 'import json,sys; print(json.load(sys.stdin)[sys.argv[1]][:10])' "$VERSION")"
  echo "mermaid $VERSION published $PUBLISHED"
  printf '{\n  "name": "swift-mermaid-upstream",\n  "private": true,\n  "dependencies": {\n    "mermaid": "%s"\n  }\n}\n' "$VERSION" > "$WORK/package.json"
  (cd "$WORK" && npm install --package-lock-only "${NPM_FLAGS[@]}")
fi

INTEGRITY="$(npm view "mermaid@$VERSION" dist.integrity)"
LOCKED="$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["packages"]["node_modules/mermaid"]["integrity"])' "$WORK/package-lock.json")"
[[ "$LOCKED" == "$INTEGRITY" ]] || { echo "lockfile integrity $LOCKED != registry $INTEGRITY" >&2; exit 1; }
(cd "$WORK" && npm ci --omit=dev "${NPM_FLAGS[@]}")
PACKAGE="$WORK/node_modules/mermaid"

python3 -I "$ROOT/Scripts/generate-third-party-notices.py" "$WORK/node_modules" "$WORK/package-lock.json" "$WORK/licenses"

if [[ "${1:-}" != "--notices" ]]; then
  mkdir -p "$WORK/mermaid"
  cp "$PACKAGE/dist/mermaid.min.js" "$WORK/mermaid/"
  (cd "$WORK/mermaid" && python3 -I - "mermaid" "$VERSION" "$INTEGRITY" > "$WORK/Upstream.json" <<'PY'
import hashlib, json, os, sys
files = {}
for root, _, names in os.walk('.'):
    for n in sorted(names):
        p = os.path.join(root, n)[2:]
        files[p] = hashlib.sha256(open(p, 'rb').read()).hexdigest()
print(json.dumps({"package": sys.argv[1], "version": sys.argv[2], "npmIntegrity": sys.argv[3], "files": dict(sorted(files.items()))}, indent=2))
PY
  )
  rm -rf "$DEST"
  mv "$WORK/mermaid" "$DEST"
  cp "$PACKAGE/LICENSE" "$ROOT/Licenses/Mermaid-LICENSE"
  cp "$WORK/Upstream.json" "$ROOT/Upstream.json"
  mkdir -p "$UPSTREAM"
  cp "$WORK/package.json" "$WORK/package-lock.json" "$UPSTREAM/"
fi
cp "$WORK/licenses/THIRD-PARTY.md" "$WORK/licenses/third-party.json" "$ROOT/Licenses/"
echo "Mermaid $VERSION: bundle, lockfile and notices are up to date."
echo "Now: set the version constant and engineVersion in Sources, add a CHANGELOG entry, run swift test and review the visual samples."

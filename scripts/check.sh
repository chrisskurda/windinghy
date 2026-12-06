#!/bin/bash
# The gate: everything CI runs, runnable locally. `scripts/check.sh [--tag vX.Y.Z | --tag robodinghy-vX.Y.Z]`
#   - every Node file parses
#   - the CLI starts in an isolated HOME
#   - versions agree (RoboDinghy: product.mjs and compat.json); with --tag, the tag matches its product's VERSION
#   - both menu-bar apps type-check (skipped with SKIP_SWIFT=1, or where swiftc is missing)
set -uo pipefail
cd "$(dirname "$0")/.."
bad=0
fail() { echo "FAIL: $*" >&2; bad=1; }

for f in host/*.mjs host/android/*.mjs host/common/*.mjs; do
    node --check "$f" 2>/dev/null || fail "$f doesn't parse"
done

# Smoke: the CLI starts and its names resolve (a parse check can't see a misplaced declaration). Isolated HOME.
smoke_home="$(mktemp -d)"
[ "$(HOME="$smoke_home" node host/dinghy.mjs config vmSnapshots 2>&1)" = "on" ] || fail "dinghy doesn't run (config vmSnapshots)"
HOME="$smoke_home" node host/dinghy.mjs config vmSnapshots off 2>&1 | grep -q "Snapshots are off" || fail "dinghy config vmSnapshots off doesn't print the risk warning"
node --input-type=module -e 'import { bundledScript } from "./host/guest-agent.mjs"; bundledScript("apps.ps1"); try { bundledScript("anything-else.ps1"); process.exit(1); } catch (e) { process.exit(/not a bundled script/.test(e.message) ? 0 : 1); }' >/dev/null 2>&1 || fail "guest-agent runs a script that is not on its bundled list (SAFE-WD-011)"
rm -rf "$smoke_home"

win="$(sed -n 's/^const VERSION = "\([^"]*\)".*/\1/p' host/dinghy.mjs | head -1)"
robo="$(sed -n 's/^export const VERSION = "\([^"]*\)".*/\1/p' host/android/product.mjs | head -1)"
compat="$(node -e 'console.log(require("./host/android/compat.json").robodinghy)' 2>/dev/null)"
[ -n "$win" ] || fail "no VERSION in host/dinghy.mjs"
[ -n "$robo" ] || fail "no VERSION in host/android/product.mjs"
[ "$robo" = "$compat" ] || fail "RoboDinghy version $robo (product.mjs) != $compat (host/android/compat.json)"

if [ "${1:-}" = "--tag" ]; then
    tag="${2:-}"
    case "$tag" in
        robodinghy-v*) [ "${tag#robodinghy-v}" = "$robo" ] || fail "tag $tag doesn't match RoboDinghy VERSION $robo" ;;
        v*)            [ "${tag#v}" = "$win" ] || fail "tag $tag doesn't match WinDinghy VERSION $win" ;;
        *) fail "tag must look like vX.Y.Z or robodinghy-vX.Y.Z" ;;
    esac
    v="${tag#robodinghy-}"; v="${v#v}"
    grep -q "^## \[$v\]\|^## \[RoboDinghy $v\]" CHANGELOG.md || fail "CHANGELOG.md has no section for $tag"
fi

if [ "${SKIP_SWIFT:-}" != "1" ] && command -v swiftc >/dev/null; then
    ( cd host/menubar && swiftc -typecheck -swift-version 5 main.swift Store.swift MainWindow.swift Tools.swift ../common/swift/*.swift 2>&1 | grep -E "error" ) && fail "WinDinghy menu-bar app doesn't type-check"
    ( cd host/menubar-android && swiftc -typecheck -swift-version 5 main.swift Product.swift Store.swift MainWindow.swift Tools.swift ../common/swift/*.swift 2>&1 | grep -E "error" ) && fail "RoboDinghy menu-bar app doesn't type-check"
fi

[ "$bad" = 0 ] && echo "check: ok (WinDinghy $win, RoboDinghy $robo)"
exit "$bad"

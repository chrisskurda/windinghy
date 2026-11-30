#!/bin/bash
# Cut a release: scripts/release.sh <windinghy|robodinghy> <X.Y.Z>
# Bumps the version, turns CHANGELOG.md's [Unreleased] into the dated section, runs the gate, commits
# "Release X.Y.Z" and tags it (vX.Y.Z, or robodinghy-vX.Y.Z). It does NOT push: pushing the tag to GitHub
# (git push origin <branch> <tag>) is what triggers .github/workflows/release.yml, so that step is yours.
set -euo pipefail
cd "$(dirname "$0")/.."
prod="${1:-}"; ver="${2:-}"
[[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && [[ "$prod" == windinghy || "$prod" == robodinghy ]] || { echo "Usage: scripts/release.sh <windinghy|robodinghy> <X.Y.Z>" >&2; exit 2; }
[ -z "$(git status --porcelain)" ] || { echo "Commit or stash your changes first." >&2; exit 1; }
if [ "$prod" = windinghy ]; then tag="v$ver"; heading="$ver"; else tag="robodinghy-v$ver"; heading="RoboDinghy $ver"; fi
git rev-parse -q --verify "refs/tags/$tag" >/dev/null && { echo "$tag already exists." >&2; exit 1; }
grep -q '^## \[Unreleased\]' CHANGELOG.md || { echo "CHANGELOG.md has no [Unreleased] section." >&2; exit 1; }
[ -n "$(awk '/^## \[Unreleased\]/{f=1;next} /^## \[/{f=0} f && NF' CHANGELOG.md)" ] || { echo "[Unreleased] is empty: write what changed first." >&2; exit 1; }

if [ "$prod" = windinghy ]; then
    sed -i '' "s/^const VERSION = \"[^\"]*\"/const VERSION = \"$ver\"/" host/dinghy.mjs
else
    sed -i '' "s/^export const VERSION = \"[^\"]*\"/export const VERSION = \"$ver\"/" host/android/product.mjs
    sed -i '' "s/\"robodinghy\": \"[^\"]*\"/\"robodinghy\": \"$ver\"/" host/android/compat.json
fi
sed -i '' "s/^## \[Unreleased\]/## [Unreleased]\n\n## [$heading] - $(date +%Y-%m-%d)/" CHANGELOG.md
scripts/check.sh --tag "$tag"
git add -A && git commit -q -m "Release $ver$([ "$prod" = robodinghy ] && echo " (RoboDinghy)")" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
git tag -a "$tag" -m "$heading"
echo "Tagged $tag at $(git rev-parse --short HEAD). To publish on GitHub:"
echo "  git push home $(git branch --show-current) $tag     # private home remote"
echo "  git push origin $(git branch --show-current) $tag   # GitHub: the tag creates the release"

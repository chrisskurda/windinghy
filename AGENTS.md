# windinghy — Repository Contract (stub)

**Layer:** repository. **Project:** standalone. **Context:** personal.
**Global contract:** `~/claude2video/repos/agents.md/CONTRACT.md`. Read it first. Anything not mentioned here is inherited unchanged.
**Contract version checked:** none. No layer existed on 2026-11-30; this stub was created so the missing-layer rule is visible. The full layer (kickoff answers, naming table, gaps audit per MAINTAINING.md sections 3 and 4) is still owed.

## What this is
WinDinghy runs a Windows ARM VM on macOS and shows Windows apps as Mac apps; RoboDinghy is the Android sibling on a shared core. See README.md and docs/design/.

## Quick Command Matrix
* **Whole gate:** `scripts/check.sh` (parse, versions, type-check both apps). CI runs the same on GitHub.
* **Enable local CI once per clone:** `scripts/install-hooks.sh`. The pre-push hook then runs the gate and installs both menu-bar apps in `~/Applications` (`scripts/deploy-local.sh`); `SKIP_CI=1` / `SKIP_DEPLOY=1` skip.
* **Release:** `scripts/release.sh <windinghy|robodinghy> X.Y.Z` bumps, tags (`vX.Y.Z` / `robodinghy-vX.Y.Z`) and stops; pushing the tag to `origin` (GitHub) creates the release from CHANGELOG.md.

## Contract gaps
Not yet audited.

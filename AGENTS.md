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

## Safety constraints
The full registry (SAFE-WD-001 to 009) is in the layer on branch `contract-layer`; carry this entry into it when that branch is merged.

* **[SAFE-WD-010] A data disk image is never deleted by WinDinghy, and Windows-side formatting touches only a blank disk with WinDinghy's data-disk serial.** Enforced in `host/dinghy.mjs`: `vm disk detach` only clears `vmDataDisk`; `dataDiskPath` refuses an image inside the VM folder (which `vm move` and reinstall remove); `dataDiskFormat` matches the serial's first word exactly, the image's size, not boot and not system, and refuses unless the disk is RAW. Checked against the live VM on 2026-12-04: a mismatched serial and a second format both refused without touching the disk.

## Lessons
* Windows reports a QEMU NVMe serial padded and with the namespace appended (`windinghydata       _00000001.`): compare its first word exactly, never a prefix (the system disk is `windinghy`). Found by probing `Get-Disk` before trusting the match (2026-12-04).
* A backslash in PowerShell or regex text inside a JavaScript template literal disappears (`\s` becomes `s`): avoid backslashes in generated PowerShell, or double them (2026-12-04).

## Contract gaps
Not yet audited.

# WinDinghy — Repository Contract

**Layer:** repository. **Project:** standalone. **Context:** personal.
**Global contract:** `CONTRACT.md` in the owner's `agents.md` repository (home remote: `chris/agents.md`). Read it first. Anything not mentioned here is inherited unchanged.
**Contract version checked:** `2.0.0` (2026-11-28)
**Size cap:** keep this file under about 400 lines; move deep specifications into `docs/` and link to them.

## What this is
WinDinghy runs Windows apps on an Apple Silicon Mac as if they were Mac apps. A Node CLI (`dinghy`, `host/*.mjs`) builds and runs a Windows 11 ARM64 VM on QEMU, and a SwiftUI menu-bar app (`host/menubar/`) fronts it. Each Windows app is shown through RDP RemoteApp by a patched FreeRDP client (`patches/`, `scripts/build-freerdp.sh`). A PowerShell payload (`payload/`) configures the guest.

State: version 0.3.0, public on GitHub, three tagged releases. This file describes the `main` branch. The `android-companion` branch adds RoboDinghy, a sibling Android product, on a shared core (`host/common/`, `host/android/`, `host/menubar-android/`); update this file when that branch merges.

**Production** is three things: any user's install (they update by pulling `main`), the owner's own daily install on the development Mac, and the owner's Windows VM with its data.

## Quick Command Matrix
*There is no task runner yet. Write "none yet" until one exists; do not invent commands.*
* **Install / Setup:** `brew install qemu node` plus the FreeRDP build dependencies listed in `scripts/build-freerdp.sh`
* **Lint & Typecheck:** none yet (`node --check host/*.mjs` is the only syntax check in use)
* **Unit Tests:** none yet
* **Live Dev Integration Tests:** none yet; the manual pass is `docs/RELEASING.md` step 1 (clean install, launch an app, snapshot and rewind, package install, folder sharing)
* **Full Build:** `host/menubar/build.sh` (this **replaces the installed app** at `~/Applications/WinDinghy.app`; set `APP=` to build elsewhere)
* **Native client build:** `scripts/build-freerdp.sh`
* **Whole gate:** `scripts/check.sh` (parse, versions, type-check both apps). CI runs the same on GitHub.
* **Enable local CI once per clone:** `scripts/install-hooks.sh`. The pre-push hook then runs the gate and installs both menu-bar apps in `~/Applications` (`scripts/deploy-local.sh`); `SKIP_CI=1` / `SKIP_DEPLOY=1` skip.
* **Release:** `scripts/release.sh <windinghy|robodinghy> X.Y.Z` bumps, tags (`vX.Y.Z` / `robodinghy-vX.Y.Z`) and stops; pushing the tag to `origin` (GitHub) creates the release from CHANGELOG.md.
* **Environment check:** `dinghy doctor`
* **Run:** `dinghy <command>`; `dinghy about` shows installed versus tested versions

## Playbooks that apply
* **publishing-and-mirrors:** the repository is public, and `main` is what users receive.
* **forks-and-vendoring:** it carries a patch set against a pinned FreeRDP commit and ships a rebuilt WinBoat guest server.
* **deploy-backup-operations:** it manages a VM with irreplaceable user data, snapshots, export and import.
* **data-formats-and-saves:** configuration file, launcher bundles, VM folder layout, and the guest policy file are persisted formats.
* **unattended-runs:** multi-agent build runs have been used on this repository.

Not listed: provenance-and-clean-room (WinBoat is used under its license with attribution, not clean-room).

## Local rule documents
* `docs/RELEASING.md`: versioning and the release checklist.
* `docs/COMPATIBILITY.md` and `host/compat.json`: the tested set of versions.
* `NOTICE.md`, `LICENSE`, `LICENSE.winboat`: credits, non-affiliation statements, upstream license.
* `docs/ROADMAP.md`: product decisions and future work.
* `docs/design/`: design documents. Each should carry a status line (contract §10).

## Overrides
None.

## Kickoff answers
* **Versioning and changelog:** Semantic Versioning, Keep a Changelog, per `docs/RELEASING.md`. Decided 2026-11-20.
* **Update channel:** the updater (`host/dinghy-update.sh`) fast-forwards the checked-out branch from `origin`. It does not consult tags. **Every push to `main` on `origin` reaches users.**
* **Remotes:** `home` is the home remote (private); `origin` is the public host. Push to both for `main` and release tags; push work in progress to `home` only.
* **Public:** yes (owner's list, 2026-11-28).
* **Test environments:** a throwaway VM created for the purpose. Never the owner's daily VM.
* **Installed copy versus working tree:** not separated yet; see Contract gaps.
* **Targets:** Apple Silicon Macs, macOS 14 or later; tested on macOS 27. Guest: Windows 11 24H2 ARM64.
* **License and attribution:** this project's license in `LICENSE`; WinBoat credited in `NOTICE.md` and `LICENSE.winboat`; not affiliated with Microsoft or WinBoat (owner, 2026-11-20).
* **Organization-managed machines:** an earlier test VM was joined to an employer's domain (contract §9, SAFE-003). Do not change policy or security settings on such a VM, or suppress its notices, without a specific go-ahead.
* **Disk budget:** the internal disk is tight. A VM is 30 GB or more. Check free space first (contract §1 Resource Preflight).
* **Sibling products:** RoboDinghy (Android), on the `android-companion` branch.
* **Localization:** not yet asked. All strings are inline English today.
* **Opening windows:** not yet asked for this repository. Never send synthetic keystrokes or clicks to the desktop (contract §9).
* **Supported editions for the Android sibling:** Google Play and AOSP only; no microG or rooting tooling (owner, 2026-11-27).

## Naming table
| Namespace | Value |
|---|---|
| Display name | WinDinghy |
| CLI | `dinghy` |
| Configuration directory | `~/.config/windinghy` (legacy: `~/.config/winboat-mac`) |
| Data directory | `~/Library/Application Support/WinDinghy/` (`vm`, `cache`) |
| Launchers | `~/Applications/WinDinghy/` |
| Bundle identifiers | `app.windinghy.menubar`; launchers `app.windinghy.<slug>` |
| Keychain service | `windinghy` |
| Environment variable prefixes | `DINGHY_` and `WINDINGHY_` (two in use; see gaps) |
| Ports | host 13389 (RDP) and 17148 (guest API), forwarded to guest 3389 and 7148 |
| Inside the guest | `WinBoat…` (inherited agent), `WinDinghy…`, and `Dinghy…` names (three schemes; see gaps) |

## Glossary
| Canonical name | Meaning | Aliases seen |
|---|---|---|
| WinDinghy | this product and its window | "the winboat app window" |
| WinBoat | the upstream Linux project whose guest agent this builds on | |
| menu-bar menu | the menu under the menu-bar icon | "file menu", "toolbar app" |
| launcher | a generated `.app` for one Windows app | "links" |
| managed VM | the QEMU VM WinDinghy creates itself | |
| advanced mode | UTM, another hypervisor, a remote host, or a custom client | |
| guest agent | the WinBoat guest server inside Windows | "guest server" |
| native client | the patched FreeRDP SDL client | "sdl-freerdp" |
| RoboDinghy | the Android sibling product | "Android companion" |

## Active Safety Constraints (Project-Specific Registry)
> **Governance Rule:** Every feature, background job, script, and refactor in this repository MUST honor all constraints listed below and in the global registry. Entries are append-only: loosening or removing one needs an owner directive and a dated `docs/adr/` entry.

* **[SAFE-WD-001] VM deletion removes only WinDinghy's own files.** A custom VM folder holding anything else is never wiped. Enforced in `host/vm.mjs` (destroy). *Not yet enforced on the "move" path; see gaps.*
* **[SAFE-WD-002] Uninstall removes only launchers that carry WinDinghy's `app.json`.** Enforced in `removeLaunchers`. *Not enforced in the stale-launcher sweep; see gaps.*
* **[SAFE-WD-003] Untested Windows builds need confirmation** ("Install Anyway" or `--allow-untested`). Enforced in `vm create`. *Skipped when the installer image cannot be parsed; see gaps.*
* **[SAFE-WD-004] Rewinding to a snapshot needs confirmation,** because it discards everything since.
* **[SAFE-WD-005] The updater never updates a checkout with local changes or diverged history.** Enforced in `host/dinghy-update.sh`.
* **[SAFE-WD-006] The logon banner is suppressed only by an explicit opt-in** (`--no-banner`) that shows a network-policy warning.
* **[SAFE-WD-007] Remote hosts in advanced mode carry an encrypted-VPN warning.** The guest API is unauthenticated plain HTTP; it must not be exposed beyond the host.
* **[SAFE-WD-008] Never set the Android emulator's experimental desktop flags** listed under `neverSet` in `host/android/compat.json` (on `android-companion`). They crash-loop the system UI.
* **[SAFE-WD-009] The Bridge Thing controller is shelved** (owner, 2026-11-27, over security concerns). Do not build it unprompted.
* **[SAFE-WD-010] A data disk image is never deleted by WinDinghy, and Windows-side formatting touches only a blank disk with WinDinghy's data-disk serial.** Enforced in `host/dinghy.mjs`: `vm disk detach` only clears `vmDataDisk`; `dataDiskPath` refuses an image inside the VM folder (which `vm move` and reinstall remove); `dataDiskFormat` matches the serial's first word exactly, the image's size, not boot and not system, and refuses unless the disk is RAW. Checked against the live VM on 2026-12-04: a mismatched serial and a second format both refused without touching the disk.

## Contract gaps
Found 2026-11-28 by reading the code; items marked *(by reading)* were not reproduced.

1. **§8 The installed copy is not the working tree.** The owner's launchers and the menu-bar app run `host/dinghy.mjs` from this checkout, so a branch switch changes what the daily tools execute.
2. **§8 Know the update channel / SAFE-005.** Users receive every push to `main`; tags and the release checklist do not gate it. Commits between releases carry the previous version number.
3. **§1 Release checklist is a gate.** 0.3.0 was tagged and published without the clean-install validation. Still not run. `host/compat.json` still gives 2026-11-20 as the validation date.
4. **§9 Prove ownership before recursive delete.** `sweepStale` removes every `.app` in the configurable `appsDir` with no marker check. *(by reading)*
5. **§9 One file list per managed object.** "Move the VM" moves three named files and deletes the source folder, dropping per-snapshot data; export omits what the docs promise. *(by reading)*
6. **§6 Secrets at runtime / SAFE-004.** The Windows password is written in plain text to the unattended-install media, which stays in the VM folder, and is passed through an environment variable that child processes inherit. *(by reading)*
7. **§6 Gates fail closed.** The untested-build warning is skipped when the installer image cannot be read. *(by reading)*
8. **§6 Binaries carry provenance.** `payload/nssm.exe` (an x86-64 binary in an ARM64 guest) and `payload/server/winboat_guest_server.exe` have no recorded source, version, hash, or rebuild steps.
9. **§6 Downloads are pinned and verified.** The driver image comes from a floating address with no hash, and a partial download can be accepted as complete. *(by reading)*
10. **§3 Machine interfaces between components.** The Swift app matches the CLI's human wording and discards the stream errors arrive on.
11. **§3 Extract before the second copy** (on `android-companion`). About 60% of the Android app's Swift is copied from this one; fixes for stuck progress, a data race, and a never-stopping poll exist only in the copy.
12. **§9 One destructive-action policy.** Three confirmation mechanisms in the CLI, including dialogs raised from core code and a "print and exit 0" refusal.
13. **§7 One-command check before the first release.** No tests, lint, CI, or task runner.
14. **§4 Naming table first.** Two environment-variable prefixes on the host and three naming schemes in the guest.
15. **§4 A threshold used twice is one symbol.** "Clock is wrong" is 30, 60, or 120 seconds depending on the call site.
16. **§4 No blind replace in strings.** A setting description in the shipped app reads "The delayBox.value applies when…".
17. **§3 File size.** `host/dinghy.mjs` (about 2,400 lines), `host/menubar/main.swift` (about 1,400), `host/vm.mjs` (about 790). These do not grow.
18. **§5 Localization.** No user-facing string goes through a translation key.
19. **§10 Status docs.** `docs/ROADMAP.md` lists shipped work as still to do; the built-in help omits most commands.
20. **§6 Security trade-offs are documented.** The antivirus exclusion, firewall openings, ignored RDP certificate, and bypassed hardware checks are not in the user docs.

## Handoff
* **Layout:** `dinghy` (wrapper) → `host/dinghy.mjs` (CLI), `host/vm.mjs` (QEMU), `host/guest.mjs` and `host/qga.mjs` (guest transport), `host/menubar/` (app), `payload/` (guest setup), `patches/` + `scripts/` (native client), `host/compat.json` (tested versions).
* **Toolchain pins:** FreeRDP commit in `patches/freerdp-base-commit.txt` and `host/compat.json`; QEMU and Node come from Homebrew, unpinned.
* **Build side effects:** `host/menubar/build.sh` overwrites the installed app. The patched client builds into the ignored `vendor/`.
* **Open branches:** `fix/menu-search-focus` (one commit, on both remotes, not merged); `android-companion`.
* **Needs owner:** run the 0.3.0 clean-install validation; decide the update channel (tags or branch head); decide whether the two public commits of `fix/menu-search-focus` merge to `main`.
* **Unverified work:** USB passthrough for non-drive devices has not been tried with real hardware, though the 0.3.0 notes list USB sharing as added. The menu search fix compiles but is untested in the real menu. Everything in Contract gaps marked *(by reading)*.
* **Known failures:** none recorded; there is no automated check to fail.
* **Testing notes:** RemoteApp fails if the same Windows user is signed in on the VM's console. Do not test with `notepad.exe` (a Store stub that exits); use `charmap.exe`. Retina needs `/scale-desktop:100 /scale-device:100`.

## Decision log
| Date | Decision | Reason | Status |
|---|---|---|---|
| 2026-11-20 | The managed QEMU VM is the first-class option; other hypervisors are advanced mode, unsupported | keep setup hands-free for new users | decided |
| 2026-11-20 | Trimmed Windows images (nano11 and similar) are advanced-only | they break Windows Update | decided |
| 2026-11-20 | Ask as little as possible of the user; drive everything from setup, fix, and commands | ease for a new user | decided |
| 2026-11-23 | USB drives are not supported as USB devices; offer their volumes as folder shares | macOS keeps drives; the workaround needed repeated admin prompts | decided |
| 2026-11-27 | Bridge Thing controller shelved | possible security holes for a nice-to-have | decided |
| 2026-11-27 | Android sibling is a separate app in this repository on a shared core | different users; one-VM assumptions in the code | decided |
| 2026-11-28 | `home` remote added; this project is public | home remote first | decided |

## Lessons
* **A generated launcher must not embed a versioned tool path.** A Homebrew upgrade removed Node's versioned directory and every launcher fell back to a different client.
* **Health checks run the tool.** The setup checker passed while QEMU could not start and launchers pointed at a deleted path.
* **Match error codes exactly.** A prefix match treated a user quitting an app as a lost VM.
* **Saving or pausing the VM freezes its clock.** Sync from the Mac after every start, restore, and resume; report only a failed sync.
* **QEMU must not be started daemonized** if its state will be saved; saving from the forked process crashed it.
* **Setup must wait for the first-logon script** before restarting the guest, or the built-in Administrator stays signed in.
* **A spike result that depended on debug flags was wrong.** Reproduce from defaults before recording it.
* **macOS shows a stale icon after a rebuild at the same path** unless the app is re-registered; the build script does this.
* Windows reports a QEMU NVMe serial padded and with the namespace appended (`windinghydata       _00000001.`): compare its first word exactly, never a prefix (the system disk is `windinghy`). Found by probing `Get-Disk` before trusting the match (2026-12-04).
* A backslash in PowerShell or regex text inside a JavaScript template literal disappears (`\s` becomes `s`): avoid backslashes in generated PowerShell, or double them (2026-12-04).

## Communication log
Entries for this repository are in the global log (COMM-013 to COMM-024) in the `agents.md` repository.

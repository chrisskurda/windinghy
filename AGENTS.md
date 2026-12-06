# WinDinghy — Repository Contract

**Layer:** repository. **Project:** standalone. **Context:** personal.
**Global contract:** `CONTRACT.md` in the owner's `agents.md` repository (private). Read it first. Anything not mentioned here is inherited unchanged.
**Contract version checked:** `2.1.0` (2026-12-04)
**Size cap:** keep this file under about 400 lines; move deep specifications into `docs/` and link to them.

## What this is
WinDinghy runs Windows apps on an Apple Silicon Mac as if they were Mac apps. A Node CLI (`dinghy`, `host/*.mjs`) builds and runs a Windows 11 ARM64 VM on QEMU, and a SwiftUI menu-bar app (`host/menubar/`) fronts it. Each Windows app is shown through RDP RemoteApp by a patched FreeRDP client (`patches/`, `scripts/build-freerdp.sh`). A PowerShell payload (`payload/`) configures the guest.

RoboDinghy is its Android sibling, on a shared core (`host/common/`, `host/common/swift/`): a Node CLI (`robodinghy`, `host/android/`) runs Google's Android Emulator headless, each Android app gets its own Mac window through scrcpy, a menu-bar app (`host/menubar-android/`) fronts it, and a helper APK (`guest-android/`) exports the app list and icons. Design: `docs/design/android-companion.md` and `docs/design/robodinghy-spec.md`.

State: WinDinghy 0.3.0, public on GitHub, three tagged releases (`v0.1.0` to `v0.3.0`). RoboDinghy 0.1.0 is a preview, never released: no `robodinghy-v*` tag until it is folded into one app that runs several guest systems (owner, 2026-12-04; see Decision log).

**Production** is four things: any user's install (they update by pulling `main`), the owner's own daily install on the development Mac, and the owner's Windows and Android VMs with their data.

## Quick Command Matrix
*There is no task runner yet. Write "none yet" until one exists; do not invent commands.*
* **Install / Setup:** `brew install qemu node` plus the FreeRDP build dependencies listed in `scripts/build-freerdp.sh`. RoboDinghy: `robodinghy setup` installs the Android SDK pieces with `sdkmanager`, and OpenJDK and scrcpy from Homebrew when missing.
* **Lint & Typecheck:** `scripts/check.sh` (`node --check` on every Node file, `swiftc -typecheck` on both apps). No linter.
* **Unit Tests:** none yet
* **Live Dev Integration Tests:** none yet; the manual pass is `docs/RELEASING.md` step 1 (clean install, launch an app, snapshot and rewind, package install, folder sharing)
* **Full Build:** none yet as one command (no root `build.sh`; see gaps). Today: `host/menubar/build.sh` and `host/menubar-android/build.sh` (each **replaces the installed app** in `~/Applications`; set `APP=` to build elsewhere), `guest-android/build.sh` (helper APK)
* **Native client build:** `scripts/build-freerdp.sh`
* **Whole gate:** `scripts/check.sh` (parse, versions, type-check both apps). CI (`.github/workflows/ci.yml`) runs the same on every push.
* **Enable local CI once per clone:** `scripts/install-hooks.sh`. The pre-push hook then runs the gate and installs both menu-bar apps in `~/Applications` (`scripts/deploy-local.sh`); `SKIP_CI=1` / `SKIP_DEPLOY=1` skip.
* **Release:** `scripts/release.sh <windinghy|robodinghy> X.Y.Z` bumps, tags (`vX.Y.Z` / `robodinghy-vX.Y.Z`) and stops; pushing the tag to `origin` (GitHub) creates the release from CHANGELOG.md.
* **Environment check:** `dinghy doctor`, `robodinghy doctor`
* **Run:** `dinghy <command>` and `robodinghy <command>`; `about` on either shows installed versus tested versions

## Build targets
Contract §7. Tiers are the owner's decision and none is set yet (gap 23). There is no root `build.sh` yet (gap 22), so commands are today's scripts. Everything is distributed as source: each user's updater builds the apps on their own Mac after a pull.

| Target | Tier | Build command | Build host and toolchain | Output | Reaches its device by | Reference device | Last built and run (date, commit, tier) |
|---|---|---|---|---|---|---|---|
| WinDinghy app, `macos-arm64` | not decided | `host/menubar/build.sh` | development Mac; `swiftc` (Command Line Tools), Node from Homebrew | `~/Applications/WinDinghy.app` (bundles the CLI, `payload/` and the native client) | the updater rebuilds it after a pull | not decided | built 2026-12-04 at `8f8b44e` by the pre-push deploy; in the owner's daily use on the development Mac |
| Native client `sdl-freerdp`, `macos-arm64` | not decided | `scripts/build-freerdp.sh` | development Mac; Homebrew cmake, ninja, SDL3 and others (script header); FreeRDP at `patches/freerdp-base-commit.txt` | `vendor/freerdp/`, bundled into the WinDinghy app | the updater rebuilds it when `patches/` or the build scripts change | not decided | built 2026-12-04 at `2727fb6`; its help text shows the new hotkey default `KMOD_NONE` (measured by a tool); owner confirmed it works in use, 2026-12-05 |
| Guest payload, `windows-arm64` | not decided | none: `payload/server/winboat_guest_server.exe` and `payload/nssm.exe` are prebuilt (gap 8); the scripts ship as written | none | `payload/`, bundled into the WinDinghy app | copied into the VM by setup | not decided | not recorded |
| RoboDinghy app, `macos-arm64` | not decided (preview) | `host/menubar-android/build.sh` | development Mac; `swiftc`, Node | `~/Applications/RoboDinghy.app` | the updater rebuilds it when RoboDinghy is installed | not decided | built 2026-12-04 at `8f8b44e` by the pre-push deploy; owner's statement of use, 2026-12-04 |
| Helper APK, `android` | not decided (preview) | `guest-android/build.sh` | development Mac; Android SDK build-tools, OpenJDK | `guest-android/build/robodinghy-helper.apk` | installed over adb by `robodinghy setup` | not decided (tested on Android Emulator 37.3.10, API 37.0 images) | built 2026-11-28 (file time); commit not recorded |

## Playbooks that apply
* **publishing-and-mirrors:** the repository is public, and `main` is what users receive.
* **forks-and-vendoring:** it carries a patch set against a pinned FreeRDP commit and ships a rebuilt WinBoat guest server.
* **deploy-backup-operations:** it manages a VM with irreplaceable user data, snapshots, export and import.
* **data-formats-and-saves:** configuration files, launcher bundles, VM folder layouts, VM export folders (`.windinghyvm`, `.robodinghyvm`), and the guest policy file are persisted formats.
* **unattended-runs:** multi-agent build runs have been used on this repository.
* **equivalence-and-performance:** the shared-core extraction had to leave WinDinghy's behavior unchanged (`docs/design/robodinghy-spec.md`, hard rule 1), and so do the one-app merge and the WinBoat replacement planned on 2026-12-04.

Not listed: provenance-and-clean-room (WinBoat is used under its license with attribution, not clean-room).

## Local rule documents
* `docs/RELEASING.md`: versioning and the release checklist.
* `docs/COMPATIBILITY.md`, `host/compat.json` and `host/android/compat.json`: the tested sets of versions.
* `NOTICE.md`, `LICENSE`, `LICENSE.winboat`: credits, non-affiliation statements, upstream license.
* `docs/ROADMAP.md`: product decisions and future work.
* `docs/design/`: design documents. Each should carry a status line (contract §10).

## Overrides
None.

## Kickoff answers
* **Versioning and changelog:** Semantic Versioning, Keep a Changelog, per `docs/RELEASING.md`. Decided 2026-11-20.
* **Update channel:** the updater (`host/dinghy-update.sh`) fast-forwards the checked-out branch from `origin`. It does not consult tags. **Every push to `main` on `origin` reaches users.**
* **What a push triggers:** CI (`.github/workflows/ci.yml`) on every branch; a `v*` or `robodinghy-v*` tag pushed to `origin` creates a GitHub release (`.github/workflows/release.yml`). Locally, the pre-push hook (`.githooks/pre-push`, enabled through `core.hooksPath`) runs the gate and, when the pushed commit is the checked-out one, rebuilds and reinstalls both menu-bar apps on the development Mac.
* **Remotes:** `home` is the home remote (private); `origin` is the public host. Push to both for `main` and release tags; push work in progress to `home` only.
* **Public:** yes (owner's list, 2026-11-28). This layer is published as written, without the private home-remote name or home-directory paths (owner, 2026-12-04; open decision 8c for this repository).
* **Test environments:** a throwaway VM created for the purpose. Never the owner's daily VM.
* **Installed copy versus working tree:** not separated yet; see Contract gaps.
* **Targets:** Apple Silicon Macs, macOS 14 or later; tested on macOS 27. Guests: Windows 11 24H2 ARM64; Android 17 (API 37.0) arm64, Google Play and AOSP images. Target tiers and reference devices: not yet asked. Build host: the development Mac (Apple M5, 16 GB) for every target (see Build targets).
* **The owner's Windows VM is also a build host** for other projects' Windows targets (context profile, 2026-12-04). It is production, never a test VM.
* **License and attribution:** this project's license in `LICENSE`; WinBoat credited in `NOTICE.md` and `LICENSE.winboat`; not affiliated with Microsoft or WinBoat (owner, 2026-11-20).
* **Organization-managed machines:** an earlier test VM was joined to an employer's domain (contract §9, SAFE-003). Do not change policy or security settings on such a VM, or suppress its notices, without a specific go-ahead.
* **Disk budget:** the internal disk is tight. A VM is 30 GB or more. Check free space first (contract §1 Resource Preflight).
* **Sibling products:** RoboDinghy (Android), merged into `main` on 2026-12-04 as an unreleased preview. Direction: one app with a driver per guest system (owner, 2026-12-04; see Decision log).
* **Localization:** not yet asked. All strings are inline English today.
* **Opening windows:** not yet asked for this repository. Never send synthetic keystrokes or clicks to the desktop (contract §9).
* **Supported editions for the Android sibling:** Google Play and AOSP only; no microG or rooting tooling (owner, 2026-11-27).

## Naming table
These identifiers are load-bearing (contract §4 Display Name Versus Load-Bearing Name, §8 Stable Identifiers). The one-app merge and any move away from the boat names use this table as their checklist. RoboDinghy's values have one definition each: `host/android/product.mjs` and `host/menubar-android/Product.swift`.

| Namespace | WinDinghy | RoboDinghy (codename) |
|---|---|---|
| Display name | WinDinghy | RoboDinghy |
| CLI | `dinghy` | `robodinghy` |
| Configuration directory | `~/.config/windinghy` (legacy: `~/.config/winboat-mac`) | `~/.config/robodinghy` |
| Data directory | `~/Library/Application Support/WinDinghy/` (`vm`, `cache`) | `~/Library/Application Support/RoboDinghy/` (`avd`, `sdk`) |
| Launchers | `~/Applications/WinDinghy/` | `~/Applications/RoboDinghy/` |
| Bundle identifiers | `app.windinghy.menubar`; launchers `app.windinghy.<slug>` | `app.robodinghy.menubar`; launchers `app.robodinghy.<slug>`; helper APK `app.robodinghy.helper` |
| Keychain service | `windinghy` | `robodinghy` (unused) |
| Environment variable prefixes | `DINGHY_` and `WINDINGHY_` (two in use; see gaps) | `ROBODINGHY_` |
| Ports | host 13389 (RDP) and 17148 (guest API), forwarded to guest 3389 and 7148 | emulator console 5580, adb 5581, gRPC 8580 |
| VM export folder | `.windinghyvm` | `.robodinghyvm` |
| Inside the guest | `WinBoat…` (inherited agent), `WinDinghy…`, and `Dinghy…` names (three schemes; see gaps) | AVD `RoboDinghy`, snapshot `robodinghy-suspend` |

## Glossary
| Canonical name | Meaning | Aliases seen |
|---|---|---|
| WinDinghy | this product and its window | "the winboat app window" |
| WinBoat | the upstream Linux project whose guest agent this builds on | |
| menu-bar menu | the menu under the menu-bar icon | "file menu", "toolbar app" |
| launcher | a generated `.app` for one Windows app | "links" |
| managed VM | the QEMU VM WinDinghy creates itself | |
| advanced mode | UTM, another hypervisor, a remote host, or a custom client | |
| guest agent | the WinBoat guest server inside Windows (to be replaced, owner 2026-12-04) | "guest server" |
| QEMU guest agent | `qemu-ga` inside Windows, reached over virtio-serial by `host/qga.mjs`; runs setup PowerShell and `dinghy exec` | "QGA" |
| native client | the patched FreeRDP SDL client | "sdl-freerdp" |
| RoboDinghy | the Android sibling product (codename) | "Android companion" |
| shared core | `host/common/` (Node) and `host/common/swift/` (Swift), used by both products | "core" |
| helper APK | RoboDinghy's in-guest exporter of the app list and icons (`guest-android/`) | |
| guest driver | planned: the per-guest-system module behind the one app (setup, power, apps, launch, health, sharing) | |

## Active Safety Constraints (Project-Specific Registry)
> **Governance Rule:** Every feature, background job, script, and refactor in this repository MUST honor all constraints listed below and in the global registry. Entries are append-only: loosening or removing one needs an owner directive and a dated `docs/adr/` entry.

* **[SAFE-WD-001] VM deletion removes only WinDinghy's own files.** A custom VM folder holding anything else is never wiped. Enforced in `host/vm.mjs` (destroy). *Not yet enforced on the "move" path; see gaps.*
* **[SAFE-WD-002] Uninstall removes only launchers that carry WinDinghy's `app.json`.** Enforced in `removeLaunchers`. *Not enforced in the stale-launcher sweep; see gaps.*
* **[SAFE-WD-003] Untested Windows builds need confirmation** ("Install Anyway" or `--allow-untested`). Enforced in `vm create`. *Skipped when the installer image cannot be parsed; see gaps.*
* **[SAFE-WD-004] Rewinding to a snapshot needs confirmation,** because it discards everything since.
* **[SAFE-WD-005] The updater never updates a checkout with local changes or diverged history.** Enforced in `host/dinghy-update.sh`.
* **[SAFE-WD-006] The logon banner is suppressed only by an explicit opt-in** (`--no-banner`) that shows a network-policy warning.
* **[SAFE-WD-007] Remote hosts in advanced mode carry an encrypted-VPN warning.** The guest API is unauthenticated plain HTTP; it must not be exposed beyond the host.
* **[SAFE-WD-008] Never set the Android emulator's experimental desktop flags** listed under `neverSet` in `host/android/compat.json`. They crash-loop the system UI.
* **[SAFE-WD-009] The Bridge Thing controller is shelved** (owner, 2026-11-27, over security concerns). Do not build it unprompted.
* **[SAFE-WD-010] A data disk image is never deleted by WinDinghy, and Windows-side formatting touches only a blank disk with WinDinghy's data-disk serial.** Enforced in `host/dinghy.mjs`: `vm disk detach` only clears `vmDataDisk`; `dataDiskPath` refuses an image inside the VM folder (which `vm move` and reinstall remove); `dataDiskFormat` matches the serial's first word exactly, the image's size, not boot and not system, and refuses unless the disk is RAW. Checked against the live VM on 2026-12-04: a mismatched serial and a second format both refused without touching the disk.
* **[SAFE-WD-011] The guest-agent path runs only scripts bundled with WinDinghy.** `host/guest-agent.mjs` sends the managed VM health, metrics and app-list requests through the QEMU guest agent, and `bundledScript` refuses any script name outside `BUNDLED_SCRIPTS`; callers cannot pass commands. `scripts/check.sh` fails when the list is widened. Threat model, 2026-12-05: the change removes an unauthenticated HTTP listener that ran administrator PowerShell and was open on every firewall profile; the agent's socket is a file in the owner's VM folder, as `dinghy exec` already relied on. The sockets are open to other local users (gap 24).

## Contract gaps
Found 2026-11-28 by reading the code; items marked *(by reading)* were not reproduced.

1. **§8 The installed copy is not the working tree.** The owner's launchers and the menu-bar app run `host/dinghy.mjs` from this checkout, so a branch switch changes what the daily tools execute.
2. **§8 Know the update channel / SAFE-005.** Users receive every push to `main`; tags and the release checklist do not gate it. Commits between releases carry the previous version number.
3. **§1 Release checklist is a gate.** 0.3.0 was tagged and published without the clean-install validation. Still not run. `host/compat.json` still gives 2026-11-20 as the validation date.
4. **§9 Prove ownership before recursive delete.** `sweepStale` removes every `.app` in the configurable `appsDir` with no marker check. *(by reading)*
5. **§9 One file list per managed object.** "Move the VM" moves three named files and deletes the source folder, dropping per-snapshot data; export omits what the docs promise. *(by reading)*
6. **§6 Secrets at runtime / SAFE-004.** The Windows password is written in plain text to the unattended-install media, which stays in the VM folder, and is passed through an environment variable that child processes inherit. *(by reading)*
7. **§6 Gates fail closed.** The untested-build warning is skipped when the installer image cannot be read. *(by reading)*
8. **§6 Binaries carry provenance.** `payload/nssm.exe` (an x86-64 binary in an ARM64 guest) and `payload/server/winboat_guest_server.exe` have no recorded source, version, hash, or rebuild steps. Both are now installed only for UTM and remote machines (2026-12-05); still in the repository and the payload.
9. **§6 Downloads are pinned and verified.** The driver image comes from a floating address with no hash, and a partial download can be accepted as complete. *(by reading)*
10. **§3 Machine interfaces between components.** The Swift app matches the CLI's human wording and discards the stream errors arrive on.
11. **§3 Extract before the second copy.** About 60% of RoboDinghy's Swift app is copied from WinDinghy's; fixes for stuck progress, a data race, and a never-stopping poll exist only in the copy. On 2026-12-04 the copy was about 2,750 lines against WinDinghy's 3,270, with about 550 in the shared kit. Planned to close with the one-app merge.
12. **§9 One destructive-action policy.** Three confirmation mechanisms in the CLI, including dialogs raised from core code and a "print and exit 0" refusal.
13. **§7 One-command check before the first release.** Partly met: `scripts/check.sh` (syntax, version consistency, Swift type-checks) runs locally and in CI. Still missing: lint, and unit tests for pure functions (quoting, sanitizing, parsing, error classification). Updated 2026-12-04.
14. **§4 Naming table first.** Two environment-variable prefixes on the host and three naming schemes in the guest.
15. **§4 A threshold used twice is one symbol.** "Clock is wrong" is 30, 60, or 120 seconds depending on the call site.
16. **§4 No blind replace in strings.** A setting description in the shipped app reads "The delayBox.value applies when…".
17. **§3 File size.** `host/dinghy.mjs` (about 2,400 lines), `host/menubar/main.swift` (about 1,400), `host/vm.mjs` (about 790). These do not grow.
18. **§5 Localization.** No user-facing string goes through a translation key.
19. **§10 Status docs.** `docs/ROADMAP.md` lists shipped work as still to do; the built-in help omits most commands.
20. **§6 Security trade-offs are documented.** The antivirus exclusion, firewall openings, ignored RDP certificate, and bypassed hardware checks are not in the user docs.
21. **§6 Downloads are pinned and verified / §7 Pinned inputs.** RoboDinghy's setup installs `emulator` and `platform-tools` through `sdkmanager`, and scrcpy and OpenJDK from Homebrew, at whatever version is current. `host/android/compat.json` records the tested versions, but setup does not enforce them. *(by reading, 2026-12-04)*
22. **§7 One build entry point.** No root `build.sh` with `--list`, `--platform` and `--all`, and no release manifest; five build scripts are run separately. Found 2026-12-04 (contract 2.1.0).
23. **§7 Target tiers.** No target has a tier; tiers and reference devices need the owner. Found 2026-12-04 (contract 2.1.0).
24. **§9 Guest sockets.** `qga.sock` and `qmp.sock` in the VM folder are mode 0755 (checked 2026-12-05): any local user who can reach the folder can run commands in Windows as SYSTEM through the agent socket. Single-user Mac today; tighten the folder and sockets to the owner.

## Handoff
* **Layout:** `dinghy` (wrapper) → `host/dinghy.mjs` (CLI), `host/vm.mjs` (QEMU), `host/guest.mjs` and `host/qga.mjs` (guest transport), `host/menubar/` (app), `payload/` (guest setup), `patches/` + `scripts/` (native client), `host/compat.json` (tested versions). RoboDinghy: `robodinghy` (wrapper) → `host/android/robodinghy.mjs` (CLI) and its modules, `host/menubar-android/` (app), `guest-android/` (helper APK), `host/android/compat.json`. Shared: `host/common/`, `host/common/swift/`. Gate, hooks and release: `scripts/`, `.githooks/`, `.github/workflows/`.
* **Toolchain pins:** FreeRDP commit in `patches/freerdp-base-commit.txt` and `host/compat.json`; QEMU and Node come from Homebrew, unpinned. Android Emulator 37.3.10, scrcpy 5.0.1 and system-image revisions are recorded as tested in `host/android/compat.json` but not enforced (gap 21).
* **Build side effects:** both apps' `build.sh` overwrite the installed apps, and so does a push from this checkout through the pre-push hook. The patched client builds into the ignored `vendor/`.
* **Open branches:** `guest-agent` (WinBoat replacement, from `main` at `acb897c`), which also holds the snapshot option; `snapshot-option` (merged into it). `fix/menu-search-focus`, `android-companion` and `contract-layer` are merged and deleted (2026-12-05, 2026-12-04).
* **Needs owner:** run the 0.3.0 clean-install validation; decide the update channel (tags or branch head); decide target tiers and reference devices; choose the product name and theme for the one app (after WinBoat is replaced); record the answer to open decision 8c and the proposals below at the next contract session.
* **Unverified work:** USB passthrough for non-drive devices has not been tried with real hardware, though the 0.3.0 notes list USB sharing as added. Everything in Contract gaps marked *(by reading)*. On the merged branch, `7e4ded4` (RoboDinghy and the shared-core extraction), `1420c68` (VM location, safer move), `2dc232b` (local CI and releases) and `2727fb6` (Right Shift hotkeys) carry no verification note. Evidence for them: the owner's daily install, built from `8f8b44e` and running this checkout's CLI, and the owner's statement on 2026-12-04, "We currently have windows and android working very well". `2727fb6` was built on 2026-12-04 and its default checked by a tool; the owner confirmed on 2026-12-05 that the Right Shift fix works in a live session, and that the menu search fix works in the real menu (owner statements, not a recorded test). Dev Drive formatting (`vm disk format` without `--ntfs`) was not run.
* **Verified 2026-12-05 against the live managed VM (daily VM, with the owner's go-ahead):** old HTTP route and new agent route returned 113 apps each, 112 byte-identical (the other differs in a Windows Store package name, not a path or icon); metrics within normal variation; `status --json`, `doctor`, clock skew (constant 721 ms) and the removal of leftover temp files. File pull checked byte-for-byte at 3 MB, empty and missing. `setup.ps1` parsed with 0 errors in both modes in the guest. **Unverified:** `setup.ps1` with `$InstallServer = $false` has not been run (it would remove the daily VM's server, which the installed apps need until updated); the menu-bar app's new polling has been type-checked only; a fresh `vm create`; the snapshot toggle dialog.
* **Left behind:** the 7148 host port forward (QEMU argument in `host/vm.mjs`) and the setup server and port 8756 are unchanged.
* **Known failures:** none. `scripts/check.sh` passed at `2727fb6` on the development Mac (2026-12-04).
* **Testing notes:** RemoteApp fails if the same Windows user is signed in on the VM's console. Do not test with `notepad.exe` (a Store stub that exits); use `charmap.exe`. Retina needs `/scale-desktop:100 /scale-device:100`.

## Decision log
| Date | Decision | Reason | Status |
|---|---|---|---|
| 2026-11-20 | The managed QEMU VM is the first-class option; other hypervisors are advanced mode, unsupported | keep setup hands-free for new users | decided |
| 2026-11-20 | Trimmed Windows images (nano11 and similar) are advanced-only | they break Windows Update | decided |
| 2026-11-20 | Ask as little as possible of the user; drive everything from setup, fix, and commands | ease for a new user | decided |
| 2026-11-23 | USB drives are not supported as USB devices; offer their volumes as folder shares | macOS keeps drives; the workaround needed repeated admin prompts | decided |
| 2026-11-27 | Bridge Thing controller shelved | possible security holes for a nice-to-have | decided |
| 2026-11-27 | Android sibling is a separate app in this repository on a shared core | different users; one-VM assumptions in the code | superseded 2026-12-04 |
| 2026-11-28 | `home` remote added; this project is public | home remote first | decided |
| 2026-12-04 | Merge `android-companion` into `main`; RoboDinghy stays an unreleased preview with no `robodinghy-v*` tag until the one-app merge | the branch also carries WinDinghy work; released codename identifiers would need a migration later. Agent's proposal; owner: "Let's do it as proposed" | decided |
| 2026-12-04 | One app runs several guest systems, with a driver per system; one VM per kind of system first, several of one kind later. Supersedes the 2026-11-27 decision | duplicated Swift app, memory shared across VMs, one app list and file handling. Agent's proposal, approved by the owner; design document owed | decided |
| 2026-12-04 | Replace WinBoat's guest server with our own agent, starting with the QEMU guest agent for the managed VM; WinBoat's server stays as the advanced-mode fallback for remote machines until our agent covers them | WinDinghy uses four of its routes; the binary cannot be rebuilt from this repository; unauthenticated HTTP. Agent's proposal, approved by the owner | decided |
| 2026-12-04 | Linux guests come after the one-app work, starting with a spike (Weston RDP RemoteApp; Virtualization.framework versus QEMU) | order only; whether Linux ships is not decided | decided |
| 2026-12-04 | macOS guests are out of scope | owner: "I don't think macos vm's fit our model though since the integration is the goal" | decided |
| 2026-12-04 | The boat theme may be dropped along with WinBoat | owner: "we'll have to figure out dropping the boat theming with the replacement of winboat, but that's a later concern" | tentative |
| 2026-12-05 | Merge `fix/menu-search-focus` into `main` | owner tried both it and the Right Shift fix: "the right shift fix works, the search fix works. I'd say merge them" | decided |
| 2026-12-05 | The managed VM no longer gets WinBoat's guest server; metrics keep today's numbers through PowerShell every 30 seconds; the 7148 port forward stays for now (changing it would alter the QEMU command line and invalidate saved states) | owner: "continue with the plan"; agent's recommendation (a) on metrics was not countermanded. Agent-decided, unreviewed: keeping the port forward | decided |
| 2026-12-05 | Windows clock: set through the QEMU agent, corrected on every menu-bar poll when over 5 seconds off, and retried for a minute after a wake | owner: the drift warning was too aggressive and a manual sync worked; root cause measured (see Lessons) | decided |
| 2026-12-05 | Snapshots and saved state can be turned off (`vmSnapshots`), with a risk warning and a normal shutdown instead | owner: "need an option to disable snapshots, possibly replace with graceful shutdown on close, warn of risks to user, but some platforms such as 128gb neo or air edu models don't have the space". RoboDinghy has the same power settings; not done yet | decided |
| 2026-12-04 | This layer is published as written in the public repository, without the private home-remote name or home-directory paths | open decision 8c, answered for this repository | decided |

## Lessons
* **A generated launcher must not embed a versioned tool path.** A Homebrew upgrade removed Node's versioned directory and every launcher fell back to a different client.
* **Health checks run the tool.** The setup checker passed while QEMU could not start and launchers pointed at a deleted path.
* **Match error codes exactly.** A prefix match treated a user quitting an app as a lost VM.
* **Saving or pausing the VM freezes its clock.** Sync from the Mac after every start, restore, and resume; report only a failed sync.
* **QEMU must not be started daemonized** if its state will be saved; saving from the forked process crashed it.
* **Setup must wait for the first-logon script** before restarting the guest, or the built-in Administrator stays signed in.
* **A spike result that depended on debug flags was wrong.** Reproduce from defaults before recording it.
* **A paused or sleeping VM leaves Windows' clock exactly as stale as the pause was; it never catches up.** Measured 2026-12-05: 60 s paused, 60.2 s behind for 15 s after resume; the agent answered within 70 ms. Set it from the Mac through the agent (`guest-set-time`, 84 ms) after every resume, and keep checking; one attempt a few seconds after a wake missed an agent that was slow to answer.
* **macOS shows a stale icon after a rebuild at the same path** unless the app is re-registered; the build script does this.
* Windows reports a QEMU NVMe serial padded and with the namespace appended (`windinghydata       _00000001.`): compare its first word exactly, never a prefix (the system disk is `windinghy`). Found by probing `Get-Disk` before trusting the match (2026-12-04).
* A backslash in PowerShell or regex text inside a JavaScript template literal disappears (`\s` becomes `s`): avoid backslashes in generated PowerShell, or double them (2026-12-04).

## Communication log
Entries for this repository are in the global log (COMM-013 to COMM-024) in the `agents.md` repository. Entries below are not yet numbered there; they move at the next contract session.

* **A layer on an unmerged branch reported as missing** · stale-instruction · 2026-12-04 · resolved
  * **Said:** the stub `AGENTS.md` on `android-companion` (2026-11-30) read "Contract version checked: none. No layer existed", "the full layer … is still owed".
  * **Understood:** (agent) this repository had no audited layer; the agent told the owner so.
  * **Meant:** a full 2.0.0 layer had been on `contract-layer` since 2026-11-28. The stub pointed there only for safety entries, and had gained SAFE-WD-010, which the full layer lacked.
  * **Cost:** one wrong statement to the owner, corrected in the same session before any change; two diverging copies of the layer for four days.
  * **Rule:** read the branch a stub points to before reporting on the layer; see the proposal below.

## Proposed for the global contract
* **A layer waiting on `contract-layer` is invisible to other branches** (`MAINTAINING.md` §3, Giving a repository its layer, step 6). Evidence: the entry above. Proposal: once the owner has read the layer, merge it into every active branch; until then, a stub on another branch copies the layer's version line and names the branch. 2026-12-04.
* **Lessons registry:** the template-literal backslash lesson above is not specific to this repository. 2026-12-04.
* **Open decision 8c:** answered for this repository (Decision log, 2026-12-04); record it in `registries/open-decisions.md`.

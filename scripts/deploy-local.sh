#!/bin/bash
# Build the menu-bar apps from this checkout and install them in ~/Applications on this Mac, relaunching
# any that is running. The same builds the updater (host/dinghy-update.sh) does after a `git pull`.
# Records the deployed commit so a repeat push of the same commit does nothing.
#   scripts/deploy-local.sh [--force]
set -euo pipefail
cd "$(dirname "$0")/.."
STAMP="$HOME/.config/windinghy/deployed-commit"
HEAD_SHA="$(git rev-parse HEAD)"
if [ "${1:-}" != "--force" ] && [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$HEAD_SHA" ] && [ -z "$(git status --porcelain host)" ]; then
    echo "deploy: ${HEAD_SHA:0:7} is already installed."; exit 0
fi
if [ -n "$(git status --porcelain host)" ]; then echo "deploy: host/ has uncommitted changes; installing the working tree anyway (the stamp isn't updated)." >&2; DIRTY=1; fi

deploy() {   # <what> <build dir> <process name> <installed .app> <log>
    local what="$1" dir="$2" proc="$3" app="$4" log="$5" running=0
    echo "deploy: building the $what..."
    pgrep -qf "$proc" && running=1
    if ! ( cd "$dir" && ./build.sh ) >"$log" 2>&1; then echo "deploy: $what build failed, see $log" >&2; return 1; fi
    if [ "$running" = 1 ]; then pkill -f "$proc" 2>/dev/null || true; sleep 1; open "$app"; echo "deploy: $what relaunched."; else echo "deploy: $what installed."; fi
}

ok=0
deploy "WinDinghy menu-bar app" host/menubar windinghy-menubar "$HOME/Applications/WinDinghy.app" /tmp/windinghy-deploy.log || ok=1
deploy "RoboDinghy menu-bar app" host/menubar-android robodinghy-menubar "$HOME/Applications/RoboDinghy.app" /tmp/robodinghy-deploy.log || ok=1
if [ "$ok" = 0 ] && [ -z "${DIRTY:-}" ]; then mkdir -p "$(dirname "$STAMP")"; echo "$HEAD_SHA" > "$STAMP"; fi
exit "$ok"

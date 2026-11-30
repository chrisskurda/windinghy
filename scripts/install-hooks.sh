#!/bin/bash
# Turn on the tracked git hooks for this clone.
cd "$(dirname "$0")/.." && git config core.hooksPath .githooks && echo "hooks: .githooks enabled (pre-push runs the gate and installs the apps on this Mac)"

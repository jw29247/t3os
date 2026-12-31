#!/usr/bin/env bash
# Merges the newest t3os into this branch, and checks that it still fits the Mac VM.
# It does not push, and it does not change a VM.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -z $(git status --porcelain) ]] || { echo "merge-upstream.sh: commit or stash your changes first" >&2; exit 1; }
git remote get-url upstream >/dev/null 2>&1 || git remote add upstream https://github.com/pingdotgg/t3os
git fetch upstream main
git merge --no-edit upstream/main || { echo "merge-upstream.sh: fix the conflicts, commit, then run mac/check.sh" >&2; exit 1; }
mac/check.sh

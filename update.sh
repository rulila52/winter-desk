#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
git rev-parse --is-inside-work-tree >/dev/null || { echo "Clone the repository to enable git updates." >&2; exit 1; }
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "Local changes detected. Commit or stash them before updating." >&2; exit 1
fi
git pull --ff-only
bash ./install.sh

#!/bin/sh
set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  printf 'Usage: %s <new-worktree-directory> [base-ref]\n' "$0" >&2
  exit 2
fi

patch_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
"$patch_dir/apply.sh" "$@"

cd -- "$1"
npm ci
cd apps/desktop
npm run build-native
npm run build
npx --no-install electron-builder --linux dir -p never

#!/bin/sh
set -eu

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  printf 'Usage: %s <new-worktree-directory> [base-ref]\n' "$0" >&2
  exit 2
fi

patch_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_dir=$(git -C "$patch_dir" rev-parse --show-toplevel)
case "$1" in
  /*) worktree=$1 ;;
  *) worktree=$PWD/$1 ;;
esac
base=$(git -C "$repo_dir" rev-parse --verify "${2:-HEAD}^{commit}")

export LC_ALL=C
set -- "$patch_dir"/[0-9][0-9][0-9][0-9]-*.patch
if [ ! -f "$1" ]; then
  printf 'No patches found in %s\n' "$patch_dir" >&2
  exit 1
fi

git -C "$repo_dir" worktree add --detach "$worktree" "$base"
git -C "$worktree" am --3way -- "$@"

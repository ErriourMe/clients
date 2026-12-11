#!/usr/bin/env bash
set -euo pipefail
umask 077

extension_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if [[ $# != 2 || $1 != prepare ]]; then
  printf 'Usage: %s prepare <patched-worktree>\n' "$0" >&2
  exit 2
fi

browser_dir=$(realpath -- "$2/apps/browser")
npm run --prefix "$browser_dir" build:desktop:chrome
build_dir=$browser_dir/build
jq -e '(.permissions | index("nativeMessaging") != null)
  and .action.default_popup == "popup/index.html"' "$build_dir/manifest.json" >/dev/null
if [[ ! -f $build_dir/popup/index.html || ! -f $build_dir/background.js ]]; then
  printf 'Incomplete Chrome build: %s\n' "$build_dir" >&2
  exit 1
fi
shopt -s nullglob
for entry in "$build_dir"/*; do
  case ${entry##*/} in
    connection.js|manifest.json) continue ;;
  esac
  cp -a -- "$entry" "$extension_dir/"
done
cp -- "$build_dir/manifest.json" "$extension_dir/"
printf 'Chrome → Load unpacked → %s\n' "$extension_dir"

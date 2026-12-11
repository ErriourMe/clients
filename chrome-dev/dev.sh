#!/usr/bin/env bash
set -euo pipefail
umask 077

extension_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if [[ ${1:-} == prepare ]]; then
  if [[ $# != 2 ]]; then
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
  exit
fi

if [[ $# -lt 1 || $# -gt 2 || ! $1 =~ ^[a-p]{32}$ ]]; then
  printf 'Usage: %s <chrome-extension-id> [desktop-executable]\n' "$0" >&2
  exit 2
fi

extension_id=$1
desktop=${2:-"$extension_dir/../../erriourwarden-chrome-dev/desktop-linked/bitwarden"}
if [[ ! -f $extension_dir/manifest.json || ! -x $desktop ]]; then
  printf 'Extension manifest or desktop executable missing: %s, %s\n' \
    "$extension_dir/manifest.json" "$desktop" >&2
  exit 1
fi
desktop=$(realpath -- "$desktop")
proxy=$(dirname -- "$desktop")/desktop_proxy
if [[ ! -x $proxy ]]; then
  printf 'Native messaging proxy not found at %s\n' "$proxy" >&2
  exit 1
fi

host=local.erriourwarden.chrome
config_dir=${XDG_CONFIG_HOME:-$HOME/.config}
manifest_paths=("$config_dir/google-chrome/NativeMessagingHosts")
if [[ -d $config_dir/net.imput.helium ]]; then
  manifest_paths+=("$config_dir/net.imput.helium/NativeMessagingHosts")
fi

connection_tmp=$(mktemp "$extension_dir/connection.XXXXXX")
manifest_tmp=
trap 'rm -f -- "$connection_tmp" "${manifest_tmp:-}"' EXIT

for manifest_dir in "${manifest_paths[@]}"; do
  mkdir -p -- "$manifest_dir"
  manifest_tmp=$(mktemp "$manifest_dir/$host.XXXXXX")
  jq -n --arg name "$host" --arg proxy "$proxy" --arg origin "chrome-extension://$extension_id/" \
    '{name: $name, description: "ErriourWarden Chrome dev connection", path: $proxy,
      type: "stdio", allowed_origins: [$origin]}' > "$manifest_tmp"
  mv -f -- "$manifest_tmp" "$manifest_dir/$host.json"
  manifest_tmp=
done

export ERRIOURWARDEN_CHROME_EXTENSION_ID=$extension_id
ERRIOURWARDEN_CHROME_TOKEN=$(openssl rand -hex 32)
export ERRIOURWARDEN_CHROME_TOKEN
printf 'export const token = "%s";\n' "$ERRIOURWARDEN_CHROME_TOKEN" > "$connection_tmp"
mv -f -- "$connection_tmp" "$extension_dir/connection.js"
trap - EXIT
exec "$desktop"

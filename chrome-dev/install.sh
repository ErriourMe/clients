#!/usr/bin/env bash
set -euo pipefail
umask 077

extension_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if [[ $# -gt 1 ]]; then
  printf 'Usage: %s [linux-unpacked-directory]\n' "$0" >&2
  exit 2
fi

package_dir=${1:-"$extension_dir/../../erriourwarden-chrome-dev/desktop-linked"}
config_dir=${BITWARDEN_APPDATA_DIR:-"${XDG_CONFIG_HOME:-$HOME/.config}/Bitwarden"}
prefix=${PREFIX:-"$HOME/.local"}
applications_dir=${XDG_DATA_HOME:-"$HOME/.local/share"}/applications

if [[ ! -x $package_dir/bitwarden || ! -x $package_dir/desktop_proxy ||
  ! -f $package_dir/resources/app.asar || ! -f $extension_dir/manifest.json ]]; then
  printf 'Build ErriourWarden and Chrome before installing. Package: %s\n' "$package_dir" >&2
  exit 1
fi
if ! LC_ALL=C grep -aq 'erriourwarden-chrome.json' "$package_dir/resources/app.asar"; then
  printf 'This ErriourWarden package does not support persistent browser pairing.\n' >&2
  exit 1
fi

extension_id=$(printf '%s' "$extension_dir" | sha256sum | cut -c1-32 | tr '0-9a-f' 'a-p')
pairing="$config_dir/erriourwarden-chrome.json"
mkdir -p -- "$config_dir" "$prefix/opt" "$prefix/bin" "$applications_dir"
install_dir=$(mktemp -d "$prefix/opt/erriourwarden.XXXXXX")
pairing_tmp=$(mktemp "$config_dir/.erriourwarden-chrome.XXXXXX")
connection_tmp=$(mktemp "$extension_dir/.connection.XXXXXX")
entry_tmp=$(mktemp "$applications_dir/.bitwarden.XXXXXX")
trap 'rm -f -- "$pairing_tmp" "$connection_tmp" "$entry_tmp"' EXIT

token=
if [[ -f $pairing ]]; then
  token=$(jq -er --arg id "$extension_id" 'select(.extensionId == $id) | .token |
    select(type == "string" and test("^[a-f0-9]{64}$"))' "$pairing" 2>/dev/null || true)
fi
if [[ -z $token ]]; then
  token=$(openssl rand -hex 32)
fi
printf '{"extensionId":"%s","token":"%s"}\n' "$extension_id" "$token" > "$pairing_tmp"
printf 'export const token = "%s";\n' "$token" > "$connection_tmp"

cp -a -- "$package_dir/." "$install_dir/"
entry_source="$extension_dir/../apps/desktop/resources/com.bitwarden.desktop.desktop"
if [[ -f $applications_dir/bitwarden.desktop ]]; then
  entry_source="$applications_dir/bitwarden.desktop"
fi
# Quote the executable path for launchers that do not use shell word splitting.
desktop_exec=$(printf '%s' "$install_dir/bitwarden" | jq -Rs .)
awk -v executable="$desktop_exec" '
  /^Name=/ { print "Name=ErriourWarden"; next }
  /^Exec=/ { print "Exec=" executable " %u"; next }
  { print }
' "$entry_source" > "$entry_tmp"

mv -f -- "$pairing_tmp" "$pairing"
mv -f -- "$connection_tmp" "$extension_dir/connection.js"
ln -sfn -- "$install_dir/bitwarden" "$prefix/bin/erriourwarden"
mv -f -- "$entry_tmp" "$applications_dir/bitwarden.desktop"
if command -v update-desktop-database >/dev/null; then
  update-desktop-database "$applications_dir" || true
fi
printf 'Installed ErriourWarden. Open it from the application menu.\n'

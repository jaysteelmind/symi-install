#!/bin/sh
# Generated immutable release installer. No Node, sudo, profile or service changes.
set -eu
umask 077
# Shared by the native bootstraps and this standalone transport installer.
download() {
  download_url=$1; download_path=$2; download_bytes=$3
  budget=$((download_bytes / 65536 + 120))
  [ "$budget" -ge 600 ] || budget=600
  [ "$budget" -le 7200 ] || budget=7200
  budget=$((3 * budget))
  deadline=$(($(date +%s) + budget))
  hard_failures=0; slow_reconnects=0; patient=0
  while [ "$hard_failures" -lt 3 ]; do
    remaining=$((deadline - $(date +%s)))
    [ "$remaining" -gt 0 ] || break
    offset=0
    [ ! -f "$download_path" ] || offset=$(wc -c < "$download_path" | tr -d ' ')
    [ "$offset" -le "$download_bytes" ] || return 1
    [ "$offset" -ne "$download_bytes" ] || return 0
    floor=65536; window=15
    if [ "$patient" -eq 1 ]; then floor=1; window=45; fi
    status=0
    code=$(curl --disable --fail --silent --location --http1.1 --max-redirs 5 --proto '=https' --proto-redir '=https' --connect-timeout 15 --speed-time "$window" --speed-limit "$floor" --max-time "$remaining" --max-filesize "$download_bytes" --continue-at - --write-out '%{http_code}' "$download_url" --output "$download_path") || status=$?
    [ "$status" -ne 0 ] || return 0
    # A full response to Range cannot be appended. Restart once without the floor.
    if [ "$status" -eq 33 ] && [ "$code" = 200 ] && [ "$offset" -gt 0 ] && [ "$patient" -eq 0 ]; then
      rm -f "$download_path"; patient=1; continue
    fi
    case "$status" in
      28)
        size=0
        [ ! -f "$download_path" ] || size=$(wc -c < "$download_path" | tr -d ' ')
        if [ "$size" -gt "$offset" ] && [ "$slow_reconnects" -lt 8 ]; then
          slow_reconnects=$((slow_reconnects + 1))
          [ "$slow_reconnects" -lt 8 ] || patient=1
          continue
        fi ;;
      5|6|7|18|35|52|55|56) ;;
      *) echo 'Release download refused' >&2; return 1 ;;
    esac
    hard_failures=$((hard_failures + 1))
  done
  echo 'Release download exhausted its time or retry budget' >&2
  return 1
}

checksum() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d ' ' -f 1; else shasum -a 256 "$1" | cut -d ' ' -f 1; fi
}
machine=$(uname -m)
system=$(uname -s)
if [ "$system:$machine" = 'Darwin:x86_64' ] && [ "$(/usr/sbin/sysctl -in sysctl.proc_translated 2>/dev/null || true)" = 1 ]; then machine=arm64; fi
case "$system:$machine" in
  Darwin:arm64) target=darwin-arm64 ;;
  Linux:x86_64) target=linux-x64 ;;
  Linux:aarch64|Linux:arm64) target=linux-arm64 ;;
  *) echo 'Unsupported Symi platform' >&2; exit 1 ;;
esac
case "$target" in
  linux-*)
    glibc=$(getconf GNU_LIBC_VERSION 2>/dev/null | awk '{print $2}')
    if [ -z "$glibc" ]; then
      if ldd --version 2>&1 | grep -qi musl; then
        echo 'Symi requires glibc; musl is unsupported' >&2
      else
        echo 'Unable to determine glibc version' >&2
      fi
      exit 1
    fi
    ;;
esac
root="${HOME:?HOME is required}/.local/share/symi/native"
path_setup=auto
[ "${SYMI_NO_MODIFY_PATH:-0}" != 1 ] || path_setup=none
while [ "$#" -gt 0 ]; do
  case "$1" in
    --root) [ "$#" -ge 2 ] || exit 2; root=$2; path_setup=none; shift 2 ;;
    --no-modify-path) path_setup=none; shift ;;
    *) echo 'Usage: install.sh [--root /absolute/path] [--no-modify-path]' >&2; exit 2 ;;
  esac
done
case "$target" in
  darwin-arm64) manager='symi-installer-darwin-arm64'; manager_bytes='9382210'; manager_sha='50f541f4b1a2d55f64dec9cbd686009fd1983ae47ffbeb3204ab417e532b1331'; min_glibc='' ;;
  linux-arm64) manager='symi-installer-linux-arm64'; manager_bytes='9329439'; manager_sha='fb3f47ba50583174e6e7ba21f121264cd8c1eb5ec9577dcb2c86701a4a667171'; min_glibc='2.30' ;;
  linux-x64) manager='symi-installer-linux-x64'; manager_bytes='9944270'; manager_sha='6c638022c1239d866a5bf6a00957aa8f14adb73a1bb1b043aa57dea9e645cbb2'; min_glibc='2.32' ;;
  *) echo 'This release has no qualified Symi payload for this platform' >&2; exit 1 ;;
esac
if [ -n "$min_glibc" ]; then
  awk -v have="$glibc" -v need="$min_glibc" 'BEGIN {split(have,a,"."); split(need,b,"."); if ((a[1]+0)<(b[1]+0)||((a[1]+0)==(b[1]+0)&&(a[2]+0)<(b[2]+0))) exit 1}' || { echo "Symi requires glibc $min_glibc or newer" >&2; exit 1; }
fi
base='https://github.com/jaysteelmind/symi-install/releases/download/v2026.12.97'
scratch=$(mktemp -d "${TMPDIR:-/tmp}/symi-install.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT
trap 'exit 130' HUP INT TERM
manager_path="$scratch/$manager"
download "$base/$manager" "$manager_path" "$manager_bytes"
[ "$(wc -c < "$manager_path" | tr -d ' ')" = "$manager_bytes" ] || { echo 'Installer size differs' >&2; exit 1; }
[ "$(checksum "$manager_path")" = "$manager_sha" ] || { echo 'Installer checksum differs' >&2; exit 1; }
chmod 700 "$manager_path"
operation=install
[ ! -e "$root/current.json" ] || operation=update
if existing=$(command -v symi 2>/dev/null) && [ "$existing" != "$root/bin/symi" ]; then
  echo "Warning: PATH resolves symi to $existing instead of $root/bin/symi" >&2
fi
"$manager_path" "$operation" --root "$root" --base-url "$base" --expect-version '2026.12.97' --expect-channel 'candidate' --migrate-service --path-setup "$path_setup"
printf 'Symi %s installed at %s/bin/symi\n' '2026.12.97' "$root"
if [ "$path_setup" = none ]; then
printf '%s\n' 'Shell setup was disabled. To use this installation in this terminal, run:'
quoted_bin=$(printf '%s' "$root/bin" | sed "s/'/'\\\\''/g")
printf 'export PATH=%s:"$PATH"; hash -r\n' "'$quoted_bin'"
fi
printf '%s\n' 'Future updates: symi update. Running Hosts are not restarted.'

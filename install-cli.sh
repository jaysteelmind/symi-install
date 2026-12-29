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
prefix="${HOME:?HOME is required}/.local"
while [ "$#" -gt 0 ]; do
  case "$1" in --prefix) [ "$#" -ge 2 ] || exit 2; prefix=$2; shift 2 ;; *) echo 'Usage: install-cli.sh [--prefix /absolute/path]' >&2; exit 2 ;; esac
done
case "$prefix" in /*) ;; *) echo 'Install prefix must be absolute' >&2; exit 2 ;; esac
case "$target" in
  darwin-arm64) archive='symi-cli-2026.12.97-darwin-arm64.tar.gz'; archive_bytes='51934871'; archive_sha='29954c7931631611145512cad8b5d4e75fb276a2df9c8699bcae462a54011623'; client_manifest='eed915b42cd798c365b9705ce9a6bd7d35f4ac727649d380711888cffa84869a' ;;
  linux-arm64) archive='symi-cli-2026.12.97-linux-arm64.tar.gz'; archive_bytes='58701986'; archive_sha='0c06fc10fcdd59e26f2c86e108a7b534e17f2e6c864b845f3b2cad674bdac008'; client_manifest='5729cf19c97039e03ee80e31fd3bc0db3a892f155c6a5ca4e2eb0e465c288c2c' ;;
  linux-x64) archive='symi-cli-2026.12.97-linux-x64.tar.gz'; archive_bytes='58848513'; archive_sha='3726645de71f227684f2c5727d39ec9fd74f3cc308ab50b0f50772ea5ada0149'; client_manifest='2fca8d2876fd4153c726ca879c49de74ce961ffb833c35a94c7b7276fa222542' ;;
  *) echo 'This release has no standalone client for this platform' >&2; exit 1 ;;
esac
base='https://github.com/jaysteelmind/symi-install/releases/download/v2026.12.97'
scratch=$(mktemp -d "${TMPDIR:-/tmp}/symi-cli-install.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT
trap 'exit 130' HUP INT TERM
download="$scratch/$archive"
download "$base/$archive" "$download" "$archive_bytes"
[ -f "$download" ] && [ ! -L "$download" ] || { echo 'Client archive is unavailable' >&2; exit 1; }
[ "$(wc -c < "$download" | tr -d ' ')" = "$archive_bytes" ] || { echo 'Client archive size differs' >&2; exit 1; }
[ "$(checksum "$download")" = "$archive_sha" ] || { echo 'Client archive checksum differs' >&2; exit 1; }
tar -xzf "$download" -C "$scratch" --no-same-owner
NODE_OPTIONS= NODE_PATH= "$scratch/payload/node/bin/node" "$scratch/payload/bootstrap/client/install.mjs" install --source "$scratch/payload" --manifest-sha "$client_manifest" --prefix "$prefix"

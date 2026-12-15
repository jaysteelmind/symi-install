#!/bin/sh
set -eu
umask 077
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
  darwin-arm64) archive='symi-cli-2026.12.88-darwin-arm64.tar.gz'; archive_bytes='51923929'; archive_sha='87a7fa7a6b9bb770904723663da99604257d5c95e26116bb89c465ab9e8a90d2'; client_manifest='c0d15928077e6c5387f59930a91fd133bc35a006e6b595ba1e1dc204e0b027c8' ;;
  linux-arm64) archive='symi-cli-2026.12.88-linux-arm64.tar.gz'; archive_bytes='58694033'; archive_sha='dfc96f4e5c05a712cb293c31024a0f8127a5ac7863c8f97c2c4d30968b7c37a3'; client_manifest='f058bf5259e6020cf446944a266741f2b670cfd1d978699fba6bee229f1491f7' ;;
  linux-x64) archive='symi-cli-2026.12.88-linux-x64.tar.gz'; archive_bytes='58841087'; archive_sha='b0b1e0e51d9941d66affb6c44df6e3ccac19298e5530e685e0c78de5da49f819'; client_manifest='9056d40c47dd76f91e12f438f3f84a9cdf2e4a56d9833335bae4b1baee1b9f38' ;;
  *) echo 'This release has no standalone client for this platform' >&2; exit 1 ;;
esac
base='https://github.com/jaysteelmind/symi-install/releases/download/v2026.12.88'
scratch=$(mktemp -d "${TMPDIR:-/tmp}/symi-cli-install.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT
trap 'exit 130' HUP INT TERM
download="$scratch/$archive"
attempt=0
until [ "$attempt" -ge 3 ]; do
  attempt=$((attempt + 1))
  curl --disable --fail --silent --show-error --location --max-redirs 5 --proto '=https' --proto-redir '=https' --connect-timeout 15 --speed-time 45 --speed-limit 1 --max-filesize "$archive_bytes" --continue-at - "$base/$archive" --output "$download" && break
done
[ -f "$download" ] && [ ! -L "$download" ] || { echo 'Client archive is unavailable' >&2; exit 1; }
[ "$(wc -c < "$download" | tr -d ' ')" = "$archive_bytes" ] || { echo 'Client archive size differs' >&2; exit 1; }
[ "$(checksum "$download")" = "$archive_sha" ] || { echo 'Client archive checksum differs' >&2; exit 1; }
tar -xzf "$download" -C "$scratch" --no-same-owner
NODE_OPTIONS= NODE_PATH= "$scratch/payload/node/bin/node" "$scratch/payload/bootstrap/client/install.mjs" install --source "$scratch/payload" --manifest-sha "$client_manifest" --prefix "$prefix"

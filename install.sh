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
root="${HOME:?HOME is required}/.local/share/symi/native"
while [ "$#" -gt 0 ]; do
  case "$1" in --root) [ "$#" -ge 2 ] || exit 2; root=$2; shift 2 ;; *) echo 'Usage: install.sh [--root /absolute/path]' >&2; exit 2 ;; esac
done
case "$target" in
  darwin-arm64) manager='symi-installer-darwin-arm64'; manager_bytes='9310786'; manager_sha='3c407f0bec1b479a2b4dd4e7413a189fe4f069fbf22928d65f0c39095030f444'; min_glibc='' ;;
  linux-arm64) manager='symi-installer-linux-arm64'; manager_bytes='9060513'; manager_sha='aff73b3b170d8437eda112ba04037805c739d8d7b767e3a069c15e62221e8f93'; min_glibc='2.30' ;;
  linux-x64) manager='symi-installer-linux-x64'; manager_bytes='9668152'; manager_sha='9c77526b9035a4091c2984dab3c95ac0c9aec22c85e545fe4e5d31d167410163'; min_glibc='2.32' ;;
  *) echo 'This release has no qualified Symi payload for this platform' >&2; exit 1 ;;
esac
if [ -n "$min_glibc" ]; then
  awk -v have="$glibc" -v need="$min_glibc" 'BEGIN {split(have,a,"."); split(need,b,"."); if ((a[1]+0)<(b[1]+0)||((a[1]+0)==(b[1]+0)&&(a[2]+0)<(b[2]+0))) exit 1}' || { echo "Symi requires glibc $min_glibc or newer" >&2; exit 1; }
fi
base='https://github.com/jaysteelmind/symi-install/releases/download/v2026.12.88'
scratch=$(mktemp -d "${TMPDIR:-/tmp}/symi-install.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT
trap 'exit 130' HUP INT TERM
manager_path="$scratch/$manager"
curl --disable --fail --silent --show-error --location --max-redirs 5 --proto '=https' --proto-redir '=https' --connect-timeout 15 --speed-time 45 --speed-limit 1 --max-filesize "$manager_bytes" "$base/$manager" --output "$manager_path"
[ "$(wc -c < "$manager_path" | tr -d ' ')" = "$manager_bytes" ] || { echo 'Installer size differs' >&2; exit 1; }
[ "$(checksum "$manager_path")" = "$manager_sha" ] || { echo 'Installer checksum differs' >&2; exit 1; }
chmod 700 "$manager_path"
operation=install
[ ! -e "$root/current.json" ] || operation=update
if existing=$(command -v symi 2>/dev/null) && [ "$existing" != "$root/bin/symi" ]; then
  echo "Warning: PATH resolves symi to $existing instead of $root/bin/symi" >&2
fi
exec "$manager_path" "$operation" --root "$root" --base-url "$base" --expect-version '2026.12.88' --expect-channel 'candidate'

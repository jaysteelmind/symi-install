# Symi installer

Install Symi:

```sh
curl -fsSL https://jaysteelmind.github.io/symi-install/install.sh | sh
```

After a successful default interactive install, answer yes to `Start Symi now? [y/N]` to launch the CLI immediately without reconnecting. Otherwise run `symi` after applying any printed activation instruction. Immediate launch does not change the current terminal PATH or directory permissions. CI, noninteractive installs, custom roots and path-setup opt-outs do not prompt; use --no-launch or SYMI_NO_LAUNCH=1 to suppress the offer explicitly. A Host with no usable model provider opens setup automatically. Use `/setup` to reopen it.

This public repository distributes exact sealed Symi releases from a private source repository. The full product is verified by an Ed25519-signed manifest. The standalone remote-only client is a separate archive with its own bundled Node copy and is pinned by the reviewed bootstrap and public roster SHA-256; it is not verified by the Go manager. No receiving-machine Node, package manager, Git checkout, compiler or registry access is required.

For macOS release 2026.12.101, curl-piped downloads are not quarantined. Browser-downloaded macOS artifacts are ad-hoc signed only and are not Apple-trusted: they are not Developer ID signed or notarized, and no Gatekeeper trust is claimed.

The optional Linux desktop integration requires system X11 libraries; a minimal headless installation does not qualify desktop control.

The full native product supports `symi update` (alias `symi upgrade`) to install the newest signed release on the same signed channel. After this release is promoted, users of versions 2026.12.89 and 2026.12.90 should rerun install.sh once to obtain `symi update` and automatic shell setup, using the command above. Version 2026.12.90's native `symi upgrade` changes binaries only; it does not configure the shell, and an older Homebrew/npm command may still win PATH. Default installation configures bash/zsh startup files automatically. The installer also creates native command links in suitable existing user-owned PATH directories and redirects verified npm command links, so the same terminal can use Symi immediately. It preserves unrelated commands and unsupported service owners. If no safe writable PATH directory is available, or an alias or function overrides Symi, follow the reported activation instruction; a subprocess cannot change its parent shell’s environment. Explicit --root, --no-modify-path, or SYMI_NO_MODIFY_PATH=1 leaves startup files untouched. Unsafe or user-edited startup files are preserved with a warning. The full product opens the terminal CLI with `symi` or `symi-cli`; use `symi web` for the browser. The bootstrap can migrate a qualified Linux user-systemd npm Host: it redirects verified, owned npm command symlinks and briefly stops and restarts the service with the same home and endpoint. The npm package is retained; reinstalling it can reclaim its command links. Unsupported services remain unchanged and are reported for manual migration. Ordinary native update does not edit startup files, restart running Hosts, or update the separate standalone client.

A published release is immutable. A defect is corrected only in a new version.

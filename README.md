# Symi installer

This public repository distributes exact sealed Symi releases from a private source repository. The full product is verified by an Ed25519-signed manifest. The standalone remote-only client is a separate archive with its own bundled Node copy and is pinned by the reviewed bootstrap and public roster SHA-256; it is not verified by the Go manager. No receiving-machine Node, package manager, Git checkout, compiler or registry access is required.

For macOS release 2026.12.91, curl-piped downloads are not quarantined. Browser-downloaded macOS artifacts are ad-hoc signed only and are not Apple-trusted: they are not Developer ID signed or notarized, and no Gatekeeper trust is claimed.

The optional Linux desktop integration requires system X11 libraries; a minimal headless installation does not qualify desktop control.

The full native product supports `symi update` (alias `symi upgrade`) to install the newest signed release on the same signed channel. After this release is promoted, users of versions 2026.12.89 and 2026.12.90 should rerun install.sh once to obtain `symi update` and automatic shell setup, then open a new terminal. Version 2026.12.90's native `symi upgrade` changes binaries only; it does not configure the shell, and an older Homebrew/npm command may still win PATH. Default installation configures bash/zsh startup files automatically; open a new terminal afterwards. Explicit --root, --no-modify-path, or SYMI_NO_MODIFY_PATH=1 leaves startup files untouched. Unsafe or user-edited startup files are preserved with a warning. Other installed commands are never overwritten. Update does not edit startup files, restart running Hosts, or update the separate standalone client.

A published release is immutable. A defect is corrected only in a new version.

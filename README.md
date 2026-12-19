# Symi installer

This public repository distributes exact sealed Symi releases from a private source repository. The full product is verified by an Ed25519-signed manifest. The standalone remote-only client is a separate archive with its own bundled Node copy and is pinned by the reviewed bootstrap and public roster SHA-256; it is not verified by the Go manager. No receiving-machine Node, package manager, Git checkout, compiler or registry access is required.

For macOS release 2026.12.90, curl-piped downloads are not quarantined. Browser-downloaded macOS artifacts are ad-hoc signed only and are not Apple-trusted: they are not Developer ID signed or notarized, and no Gatekeeper trust is claimed.

The optional Linux desktop integration requires system X11 libraries; a minimal headless installation does not qualify desktop control.

From release 2026.12.90, the full native product supports `symi upgrade` to install the newest signed release on the same signed channel. Version 2026.12.89 users must run install.sh once after 2026.12.90 is published to obtain the command. Put the installed bin directory on PATH using the command printed by the installer. Upgrade does not restart running Hosts or update the separate standalone client. The first real command-driven upgrade between signed releases requires a later release than 2026.12.90.

A published release is immutable. A defect is corrected only in a new version.

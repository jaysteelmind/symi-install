# Symi installer

This public repository distributes exact sealed Symi releases from a private source repository. The full product is verified by an Ed25519-signed manifest. The standalone remote-only client is a separate archive with its own bundled Node copy and is pinned by the reviewed bootstrap and public roster SHA-256; it is not verified by the Go manager. No receiving-machine Node, package manager, Git checkout, compiler or registry access is required.

For macOS release 2026.12.89, curl-piped downloads are not quarantined. Browser-downloaded macOS artifacts are ad-hoc signed only and are not Apple-trusted: they are not Developer ID signed or notarized, and no Gatekeeper trust is claimed.

The optional Linux desktop integration requires system X11 libraries; a minimal headless installation does not qualify desktop control.

A published release is immutable. A defect is corrected only in a new version.

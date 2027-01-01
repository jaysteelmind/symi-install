# Security

Use only the HTTPS Pages bootstrap and exact versioned GitHub Release assets. The first bootstrap download is hash-pinned by the published script but remains a first-download trust boundary. Full-product assets are admitted only after manifest signature and exact hash verification. The standalone client uses exact bootstrap/roster hashes and its unchanged native installer; it has a separate Node copy and does not use the Go signature verifier.

For macOS release 2026.12.103, curl-piped downloads are not quarantined. Browser-downloaded macOS artifacts are ad-hoc signed only and are not Apple-trusted: they are not Developer ID signed or notarized, and no Gatekeeper trust is claimed.

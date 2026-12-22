# Changelog

## 0.1.0 — 2026-12-22

Initial release of the Owncast NS8 module (rootless baseline).

### Added

- Rootless Owncast container (`owncast/owncast`, pinned by tag + digest) with a
  persistent `/app/data` volume (SQLite DB, emoji, logos, metrics, backups;
  the transient `hls/` working directory is excluded from backup).
- Web player and admin on 8080, published on a loopback port and reverse-proxied
  through Traefik with TLS (optional Let's Encrypt and HTTP→HTTPS redirect).
- RTMP ingest on 1935, published directly on the host, with a selectable
  **reach** as a runtime setting:
  - **public** — opened to everyone via a node firewall public service;
  - **LAN only** — opened to the private (RFC 1918) address space via firewall
    rich rules.
- **Admin protection** (switch independent of the ingest reach): **public**, or
  **internal** with a path-bound Traefik router and an `ipAllowList` middleware
  covering the whole admin surface (`/admin` and `/api/admin`). The network(s)
  allowed to reach the admin surface are a runtime configuration value, not
  hard-coded.
- First-run rotation of the Owncast default admin password and stream key, both
  generated to satisfy Owncast's credential rules and kept in a `0600` secrets
  file (never in the agent environment / Redis). The stream key is applied
  through the admin API after start.
- Backup, restore and clone support (settings + `/app/data`).

### Not yet included (designed, planned for a later release)

- Dedicated WireGuard ingest (switch A = WireGuard, switch B) — requires a
  rootful container; deliberately deferred to keep 0.1.0 on the rootless
  baseline.
- RTMPS terminator (switch C) for the public ingest.

The validation step rejects these two options for now rather than silently
ignoring them.

# ns8-owncast

[Owncast](https://owncast.online/) is a self-hosted live video streaming and
chat server — a single-binary alternative to streaming to a third-party
platform. This is its [NethServer 8](https://docs.nethserver.org/) module: one
rootless container running the official `owncast/owncast` image, with the
ingest, routing and admin protection wired into the NS8 platform.

> Status: initial release (0.1.x). Not yet promoted to stable.

## What the module manages

- **Web player + admin (8080)** behind Traefik with automatic TLS, published on
  a loopback port.
- **RTMP ingest (1935)** with a selectable reach:
  - **public** — reachable from the internet;
  - **LAN only** — reachable from the private (RFC 1918) address space, not
    from the public internet.
- **Admin protection** — the admin surface (`/admin` and the admin API
  `/api/admin`) can be left **public** (protected only by Owncast's own login)
  or set **internal**: a path-bound Traefik router with an `ipAllowList` over
  the whole admin surface, independent of the ingest reach.
- **First-run secret rotation** — Owncast ships with well-known default
  credentials (admin password `abc123`, stream key `abc123`); the module
  generates a strong admin password and stream key on first setup.
- **Backup / restore / clone** of the module settings and the `/app/data`
  volume.

### Planned for a later release (designed, not yet shipped)

- **Dedicated WireGuard ingest** — reaching the ingest only through an isolated
  WireGuard tunnel (its own key pair and subnet, not the cluster WireGuard),
  with in-UI peer management and client-config delivery (QR code + file). This
  requires a rootful container and is deliberately left out of 0.1.0.
- **RTMPS terminator** — a TLS front-end for the public ingest so the stream
  key and video are not sent in clear over the internet.

The full design is recorded in the module design note; the UI in 0.1.0 offers
only the public / LAN reach and the public / internal admin mode.

## Configuration notes

- The ingest reach, the admin protection mode and the management network(s)
  allowed to reach the admin surface are all **runtime settings** (changed on
  the module's Settings page), never compiled in.
- The RTMP ingest URL for a broadcaster (e.g. OBS) is
  `rtmp://<web-host>:1935/live`, authenticated with the stream key.

## Ports

- The web/admin port (container 8080) is published on `127.0.0.1:<loopback>`
  and reverse-proxied by Traefik.
- The RTMP ingest (1935) is published directly on the host. Because 1935 is
  above 1024 it needs no privilege and no DNAT redirect under rootless Podman;
  the node firewall only decides the source scope (public or LAN). The fixed
  port is why the module is limited to one instance per node
  (`max-per-node=1`).

## Backup

The `/app/data` volume (database, emoji, logos, metrics, backups) is included in
the module backup; the transient HLS working directory is excluded.

## Build

```
bash build-images.sh
```

See [`CHANGELOG.md`](CHANGELOG.md) for the release history.

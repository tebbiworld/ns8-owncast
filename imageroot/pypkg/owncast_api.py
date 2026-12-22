#
# Copyright (C) 2026 tebbi
# SPDX-License-Identifier: GPL-3.0-or-later
#

"""Minimal client for Owncast's admin API (stdlib only).

Verified against owncast v0.3.0 (webserver/router/middleware/auth.go,
webserver/handlers/admin/config.go):

- Admin endpoints live under /api/admin/... and are HTTP Basic protected with
  the fixed username "admin" and the admin password.
- Mutating admin calls additionally require the header
  "X-Owncast-CSRF-Protection: 1"; without it the request is refused.

The server is reached over the loopback port Traefik also proxies, so no TLS
and no host name are involved here.
"""

import base64
import http.client
import json
import urllib.error
import urllib.request

CSRF_HEADER = "X-Owncast-CSRF-Protection"


class OwncastApiError(RuntimeError):
    pass


def _auth_header(admin_password):
    raw = f"admin:{admin_password}".encode()
    return "Basic " + base64.b64encode(raw).decode()


def _request(base_url, path, admin_password, payload=None, method="GET", timeout=15):
    url = base_url.rstrip("/") + path
    data = None
    headers = {"Authorization": _auth_header(admin_password), CSRF_HEADER: "1"}
    if payload is not None:
        data = json.dumps(payload).encode()
        headers["Content-Type"] = "application/json"
        method = "POST"
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            body = resp.read().decode(errors="replace")
            return resp.status, body
    except urllib.error.HTTPError as exc:
        raise OwncastApiError(
            f"{method} {path} -> HTTP {exc.code}: {exc.read().decode(errors='replace')[:300]}"
        ) from exc
    except urllib.error.URLError as exc:
        raise OwncastApiError(f"{method} {path} -> {exc.reason}") from exc
    except (http.client.HTTPException, OSError) as exc:
        # The admin HTTP port accepts connections a moment before Owncast is
        # ready to answer; while it initialises it closes the socket without a
        # response (RemoteDisconnected/BadStatusLine) or resets it. urllib does
        # not wrap these in URLError, so catch them here and surface the module
        # error type the pollers retry on, instead of crashing the action.
        raise OwncastApiError(f"{method} {path} -> {exc}") from exc


def set_stream_keys(base_url, admin_password, keys):
    """Replace the stream keys. `keys` is a list of (key, comment) tuples.
    POST /api/admin/config/streamkeys with {"value":[{"key":..,"comment":..}]}.
    Owncast rejects an empty list, so pass at least one key."""
    value = [{"key": k, "comment": c} for k, c in keys]
    status, body = _request(base_url, "/api/admin/config/streamkeys",
                            admin_password, payload={"value": value})
    if status // 100 != 2:
        raise OwncastApiError(f"set_stream_keys -> HTTP {status}: {body[:300]}")
    return body


def get_status(base_url, admin_password, timeout=10):
    """GET /api/admin/status — used to probe that the admin API is up and the
    admin password is accepted."""
    return _request(base_url, "/api/admin/status", admin_password, timeout=timeout)

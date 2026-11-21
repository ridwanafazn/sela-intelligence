#!/usr/bin/env python3
"""Local CORS proxy for the SELA Flutter web spike.

The Go API does not send CORS headers because the production target is a native
Android client. For browser development, run this proxy and point the Flutter
app at it:

    python tool/dev_proxy.py --port 8081 --target http://127.0.0.1:8080

Then:

    flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8081/api/v1

This proxy is for local development only. Do not use it in production.
"""

from __future__ import annotations

import argparse
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib import error, request

HOP_BY_HOP = {
    "connection",
    "keep-alive",
    "proxy-authenticate",
    "proxy-authorization",
    "te",
    "trailers",
    "transfer-encoding",
    "upgrade",
    "content-length",
    "content-encoding",
    "access-control-allow-origin",
    "access-control-allow-headers",
    "access-control-allow-methods",
    "access-control-expose-headers",
}

CORS_HEADERS = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, POST, PUT, PATCH, DELETE, OPTIONS",
    "Access-Control-Allow-Headers": (
        "Authorization, Content-Type, Idempotency-Key, If-Match, Accept"
    ),
    "Access-Control-Expose-Headers": "Retry-After, X-Request-Id",
    "Access-Control-Max-Age": "600",
}


class ProxyHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    target = "http://127.0.0.1:8080"

    def do_OPTIONS(self) -> None:  # noqa: N802
        self.send_response(204)
        for key, value in CORS_HEADERS.items():
            self.send_header(key, value)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self) -> None:  # noqa: N802
        self._proxy()

    def do_POST(self) -> None:  # noqa: N802
        self._proxy()

    def do_PUT(self) -> None:  # noqa: N802
        self._proxy()

    def do_PATCH(self) -> None:  # noqa: N802
        self._proxy()

    def do_DELETE(self) -> None:  # noqa: N802
        self._proxy()

    def _proxy(self) -> None:
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length > 0 else None

        headers = {
            key: value
            for key, value in self.headers.items()
            if key.lower()
            not in {
                "host",
                "content-length",
                "accept-encoding",
                "connection",
                "origin",
                "referer",
            }
        }

        url = f"{self.target.rstrip('/')}{self.path}"
        upstream_request = request.Request(
            url,
            data=body,
            headers=headers,
            method=self.command,
        )

        try:
            with request.urlopen(upstream_request, timeout=130) as upstream:
                payload = upstream.read()
                status = upstream.status
                response_headers = dict(upstream.headers.items())
        except error.HTTPError as exc:
            payload = exc.read()
            status = exc.code
            response_headers = dict(exc.headers.items())
        except Exception as exc:  # noqa: BLE001 - proxy must return a response
            payload = json.dumps(
                {
                    "error": {
                        "code": "PROXY_ERROR",
                        "message": f"Proxy could not reach the API: {exc}",
                        "details": [],
                    }
                }
            ).encode("utf-8")
            status = 502
            response_headers = {"Content-Type": "application/json"}

        self.send_response(status)
        for key, value in response_headers.items():
            if key.lower() in HOP_BY_HOP:
                continue
            self.send_header(key, value)
        for key, value in CORS_HEADERS.items():
            self.send_header(key, value)
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(payload)

    def log_message(self, fmt: str, *args) -> None:
        sys.stderr.write(f"[proxy] {self.command} {self.path} -> {fmt % args}\n")


def main() -> None:
    parser = argparse.ArgumentParser(description="SELA local CORS proxy")
    parser.add_argument("--port", type=int, default=8081)
    parser.add_argument("--target", default="http://127.0.0.1:8080")
    args = parser.parse_args()

    ProxyHandler.target = args.target.rstrip("/")
    server = ThreadingHTTPServer(("127.0.0.1", args.port), ProxyHandler)
    print(f"SELA dev proxy listening on http://127.0.0.1:{args.port}")
    print(f"Forwarding to {ProxyHandler.target}")
    print(
        "Use: flutter run -d chrome "
        f"--dart-define=API_BASE_URL=http://127.0.0.1:{args.port}/api/v1"
    )
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopping proxy.")
    finally:
        server.server_close()


if __name__ == "__main__":
    main()

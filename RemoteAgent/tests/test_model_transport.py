"""Transport rules shared by health, discovery, telemetry, and benchmarks."""

from __future__ import annotations

import os
import socket
import ssl
import sys
import threading
import unittest
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from unittest import mock

AGENT_DIR = Path(__file__).resolve().parents[1]
if str(AGENT_DIR) not in sys.path:
    sys.path.insert(0, str(AGENT_DIR))

from agent_core import urlopen_no_redirect  # noqa: E402


class ModelTransportTests(unittest.TestCase):
    def test_plain_http_is_direct_and_never_initializes_tls_or_follows_redirects(self) -> None:
        class ModelServer(BaseHTTPRequestHandler):
            def do_GET(self) -> None:
                if self.path == "/redirect":
                    self.send_response(302)
                    self.send_header("Location", "/models")
                    self.end_headers()
                else:
                    self.send_response(200)
                    self.end_headers()
                    self.wfile.write(b'{"data":[{"id":"demo"}]}')

            def log_message(self, format: str, *args: object) -> None:
                pass

        with HTTPServer(("127.0.0.1", 0), ModelServer) as server:
            worker = threading.Thread(target=server.serve_forever, kwargs={"poll_interval": 0.01})
            worker.start()
            try:
                base = f"http://127.0.0.1:{server.server_port}"
                with (
                    mock.patch.dict(os.environ, {"http_proxy": "http://127.0.0.1:1", "no_proxy": ""}),
                    mock.patch.object(
                        ssl.SSLContext, "load_default_certs",
                        side_effect=AssertionError("plain HTTP loaded TLS certificates"),
                    ),
                ):
                    with urlopen_no_redirect(urllib.request.Request(base + "/models"), 1) as response:
                        self.assertEqual(response.read(), b'{"data":[{"id":"demo"}]}')
                    with self.assertRaises(urllib.error.HTTPError) as error:
                        urlopen_no_redirect(urllib.request.Request(base + "/redirect"), 1)
                    with error.exception as refused:
                        self.assertEqual(refused.code, 302)
            finally:
                server.shutdown()
                worker.join()

    def test_https_uses_verified_tls(self) -> None:
        def verify(context: ssl.SSLContext, sock: socket.socket, **options: object) -> None:
            self.assertEqual(context.verify_mode, ssl.CERT_REQUIRED)
            self.assertTrue(context.check_hostname)
            self.assertEqual(options["server_hostname"], "127.0.0.1")
            raise ConnectionRefusedError("stop before connecting")

        with (
            mock.patch.object(socket, "create_connection", return_value=mock.Mock(spec=socket.socket)),
            mock.patch.object(ssl.SSLContext, "wrap_socket", new=verify),
        ):
            request = urllib.request.Request("https://127.0.0.1:1/models")
            with self.assertRaisesRegex(urllib.error.URLError, "stop before connecting"):
                urlopen_no_redirect(request, 1)

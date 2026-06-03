from __future__ import annotations

import argparse
import json
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

from calculator_engine import CalculationError, calculate

_WEB_ROOT = Path(__file__).with_name("web")
_INDEX_HTML = _WEB_ROOT / "index.html"


class CalculatorRequestHandler(BaseHTTPRequestHandler):
    server_version = "KakulatorPython/1.0"

    def do_OPTIONS(self) -> None:
        self._send_empty(HTTPStatus.NO_CONTENT)

    def do_GET(self) -> None:
        path = urlparse(self.path).path

        if path in {"/", "/index.html"}:
            self._send_html(_INDEX_HTML)
            return

        if path == "/health":
            self._send_json(HTTPStatus.OK, {"status": "ok"})
            return

        self._send_json(HTTPStatus.NOT_FOUND, {"error": "Endpoint tidak ditemukan"})

    def do_POST(self) -> None:
        path = urlparse(self.path).path

        if path != "/calculate":
            self._send_json(HTTPStatus.NOT_FOUND, {"error": "Endpoint tidak ditemukan"})
            return

        try:
            payload = self._read_json()
            expression = str(payload.get("expression", ""))
            result = calculate(expression)
        except json.JSONDecodeError:
            self._send_json(HTTPStatus.BAD_REQUEST, {"error": "JSON tidak valid"})
            return
        except CalculationError as exc:
            self._send_json(HTTPStatus.BAD_REQUEST, {"error": str(exc)})
            return

        self._send_json(HTTPStatus.OK, {"result": result})

    def log_message(self, format: str, *args: object) -> None:
        return

    def _read_json(self) -> dict[str, object]:
        content_length = int(self.headers.get("Content-Length", "0"))
        raw_body = self.rfile.read(content_length)
        payload = json.loads(raw_body.decode("utf-8"))

        if not isinstance(payload, dict):
            raise CalculationError("JSON harus berupa object")

        return payload

    def _send_empty(self, status: HTTPStatus) -> None:
        self.send_response(status)
        self._send_common_headers()
        self.end_headers()

    def _send_json(self, status: HTTPStatus, payload: dict[str, object]) -> None:
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self._send_common_headers()
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _send_html(self, path: Path) -> None:
        try:
            body = path.read_bytes()
        except FileNotFoundError:
            self._send_json(HTTPStatus.NOT_FOUND, {"error": "Halaman web tidak ditemukan"})
            return

        self.send_response(HTTPStatus.OK)
        self._send_common_headers()
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _send_common_headers(self) -> None:
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")


def run(host: str, port: int) -> None:
    server = ThreadingHTTPServer((host, port), CalculatorRequestHandler)
    print(f"Python calculator API running at http://{host}:{port}")
    server.serve_forever()


def main() -> None:
    parser = argparse.ArgumentParser(description="Run the Kakulator Python API.")
    parser.add_argument("--host", default="localhost")
    parser.add_argument("--port", default=3000, type=int)
    args = parser.parse_args()

    run(args.host, args.port)


if __name__ == "__main__":
    main()

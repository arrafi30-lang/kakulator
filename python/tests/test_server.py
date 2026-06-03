from __future__ import annotations

import json
import sys
import threading
import unittest
import urllib.error
import urllib.request
from http.server import ThreadingHTTPServer
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from server import CalculatorRequestHandler


class CalculatorServerTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.server = ThreadingHTTPServer(("localhost", 0), CalculatorRequestHandler)
        cls.base_url = f"http://localhost:{cls.server.server_port}"
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()

    @classmethod
    def tearDownClass(cls) -> None:
        cls.server.shutdown()
        cls.thread.join(timeout=2)
        cls.server.server_close()

    def test_health(self) -> None:
        with urllib.request.urlopen(f"{self.base_url}/health", timeout=2) as response:
            payload = json.loads(response.read().decode("utf-8"))

        self.assertEqual(response.status, 200)
        self.assertEqual(payload, {"status": "ok"})

    def test_root_serves_web_ui(self) -> None:
        with urllib.request.urlopen(f"{self.base_url}/", timeout=2) as response:
            body = response.read().decode("utf-8")

        self.assertEqual(response.status, 200)
        self.assertIn("text/html", response.headers["Content-Type"])
        self.assertIn("<title>Kakulator Python</title>", body)
        self.assertIn('fetch("/calculate"', body)

    def test_calculate(self) -> None:
        response = self._post_json("/calculate", {"expression": "7+5"})

        self.assertEqual(response["status"], 200)
        self.assertEqual(response["body"], {"result": "12"})

    def test_rejects_json_array(self) -> None:
        response = self._post_json("/calculate", ["7+5"])

        self.assertEqual(response["status"], 400)
        self.assertEqual(response["body"], {"error": "JSON harus berupa object"})

    def _post_json(self, path: str, payload: object) -> dict[str, object]:
        request = urllib.request.Request(
            f"{self.base_url}{path}",
            data=json.dumps(payload).encode("utf-8"),
            headers={"Content-Type": "application/json"},
            method="POST",
        )

        try:
            with urllib.request.urlopen(request, timeout=2) as response:
                body = json.loads(response.read().decode("utf-8"))
                return {"status": response.status, "body": body}
        except urllib.error.HTTPError as exc:
            body = json.loads(exc.read().decode("utf-8"))
            return {"status": exc.code, "body": body}


if __name__ == "__main__":
    unittest.main()

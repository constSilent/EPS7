import json
import time
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer

def _ts() -> str:
    return time.strftime("%H:%M:%S")

def _make_handler(controller):
    class Handler(BaseHTTPRequestHandler):
        # wyciszamy defaultowe logi http.server, robimy własne
        def log_message(self, fmt, *args):
            return

        def _headers(self, code=200):
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Allow-Methods", "POST, OPTIONS")
            self.send_header("Access-Control-Allow-Headers", "Content-Type")
            self.end_headers()

        def do_OPTIONS(self):
            self._headers(204)

        def do_POST(self):
            try:
                length = int(self.headers.get("Content-Length", "0"))
                body = self.rfile.read(length) if length > 0 else b""
                data = json.loads(body.decode("utf-8") or "{}")
            except Exception:
                data = {}

            if self.path == "/ping":
                frm = str(data.get("from", "unknown"))
                msg = str(data.get("message", ""))
                mid = str(data.get("id", ""))
                # log do konsoli
                print(f"[{_ts()}] /ping  from={frm!r} id={mid} len={len(msg)}", flush=True)
                try:
                    controller.pingReceived.emit(frm, msg, mid)
                except Exception:
                    pass
                self._headers(200)
                self.wfile.write(b'{"ok":true}')
                return

            if self.path == "/heartbeat":
                # log do konsoli
                ip = self.client_address[0] if self.client_address else "?"
                print(f"[{_ts()}] /heartbeat  ✓  from {ip}", flush=True)
                try:
                    controller.heartbeat.emit()
                except Exception:
                    pass
                self._headers(200)
                self.wfile.write(b'{"ok":true}')
                return

            self._headers(404)
            self.wfile.write(b'{"error":"not found"}')

    return Handler

def start_server(controller, host="127.0.0.1", port=5000):
    """Uruchamia HTTPServer w wątku-daemon i zwraca (httpd, thread)."""
    Handler = _make_handler(controller)
    httpd = HTTPServer((host, port), Handler)
    t = threading.Thread(target=httpd.serve_forever, daemon=True)
    t.start()
    print(f"[{_ts()}] HTTP bridge listening on http://{host}:{port}", flush=True)
    return httpd, t

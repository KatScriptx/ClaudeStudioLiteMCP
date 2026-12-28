"""Tiny local receiver: the browser POSTs a generated image here, it lands on disk.

    py recv_png.py <out_dir> [port=8791]

Then in the ChatGPT tab (browser tool javascript), with the finished image on screen:
    const i=[...document.querySelectorAll('img')].filter(i=>i.naturalWidth>500).pop();
    const b=await (await fetch(i.src)).blob();
    await (await fetch('http://127.0.0.1:8791/sheet6.png',{method:'POST',body:b})).text()
Stop it by its PID when done.
"""
import http.server
import os
import sys

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 8791


class H(http.server.BaseHTTPRequestHandler):
    def _cors(self):
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "*")
        self.send_header("Access-Control-Allow-Private-Network", "true")

    def do_OPTIONS(self):
        self.send_response(204)
        self._cors()
        self.end_headers()

    def do_POST(self):
        name = os.path.basename(self.path.strip("/")) or "upload.png"
        data = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        with open(os.path.join(OUT, name), "wb") as f:
            f.write(data)
        self.send_response(200)
        self._cors()
        self.end_headers()
        self.wfile.write(f"saved {name} {len(data)}".encode())


os.makedirs(OUT, exist_ok=True)
http.server.HTTPServer(("127.0.0.1", PORT), H).serve_forever()

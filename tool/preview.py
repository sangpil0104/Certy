"""Run the bundled Certy web build on loopback only. No browser automation."""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit
import sys

ROOT = Path(__file__).resolve().parents[1] / "build" / "web"
PORT = 4173


class CertyHandler(SimpleHTTPRequestHandler):
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".js": "text/javascript",
        ".mjs": "text/javascript",
        ".wasm": "application/wasm",
        ".ttf": "font/ttf",
        ".gz": "application/gzip",
    }

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def send_head(self):
        if self.headers.get("Host") not in (f"localhost:{PORT}", f"127.0.0.1:{PORT}"):
            return self.send_error(400)
        path = Path(self.translate_path(urlsplit(self.path).path)).resolve()
        if ROOT not in path.parents and path != ROOT:
            return self.send_error(403)
        return super().send_head()

    def list_directory(self, path):
        return self.send_error(404)

    def end_headers(self):
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("X-Frame-Options", "DENY")
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, *args):
        # Never log OAuth callback query strings.
        pass


if __name__ == "__main__":
    needed = (
        "index.html", "main.dart.js", "flutter_bootstrap.js", "scan.js",
        "assets/assets/fonts/PretendardVariable.ttf", "canvaskit/canvaskit.wasm",
        "scan-assets/kor.traineddata.gz", "scan-assets/eng.traineddata.gz",
        "scan-assets/pdf.min.mjs", "scan-assets/pdf.worker.min.mjs",
        "scan-assets/worker.min.js", "scan-assets/tesseract.esm.min.js",
    )
    missing = [name for name in needed if not (ROOT / name).is_file()]
    if missing:
        sys.exit("Missing Certy files: " + ", ".join(missing))
    if "--check" in sys.argv:
        print("Certy web bundle OK")
        sys.exit(0)
    try:
        with ThreadingHTTPServer(("127.0.0.1", PORT), CertyHandler) as server:
            print(f"Certy   http://localhost:{PORT}/")
            print("Open the address in your browser. Press Ctrl+C to stop.")
            server.serve_forever()
    except KeyboardInterrupt:
        pass
    except OSError as exc:
        sys.exit(f"Certy could not start on port {PORT}. {exc}")

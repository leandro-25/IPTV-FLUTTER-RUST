import http.server
import socketserver
import os

PORT = 8093
DIRECTORY = "frontend/build/web"

class SPAHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIRECTORY, **kwargs)

    def do_GET(self):
        path = self.translate_path(self.path)
        if not os.path.exists(path) and not self.path.startswith("/assets/"):
            self.path = "/index.html"
        return super().do_GET()

with socketserver.TCPServer(("127.0.0.1", PORT), SPAHandler) as httpd:
    print(f"Serving {DIRECTORY} on http://127.0.0.1:{PORT}")
    httpd.serve_forever()

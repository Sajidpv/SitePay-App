#!/usr/bin/env python3
"""SPA-fallback static server for build/web (mimics the .htaccess behaviour).

usage: python3 tool/serve.py [port] [dir]
Unknown *app* paths get index.html; missing real files (has an extension) get 404.html with 404.
"""
import http.server, os, sys

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8099
ROOT = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), '..', 'build', 'web'))
TYPES = {'.wasm': 'application/wasm', '.otf': 'font/otf', '.webmanifest': 'application/manifest+json', '.mjs': 'text/javascript'}


class H(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):
        super().__init__(*a, directory=ROOT, **k)

    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, **TYPES}

    def do_GET(self):
        path = self.path.split('?')[0].split('#')[0]
        fs = os.path.join(ROOT, path.lstrip('/'))
        if path != '/' and not os.path.exists(fs):
            if os.path.splitext(path)[1]:
                self.send_response(404)
                body = open(os.path.join(ROOT, '404.html'), 'rb').read() if os.path.exists(os.path.join(ROOT, '404.html')) else b'404'
                self.send_header('Content-Type', 'text/html; charset=utf-8')
                self.send_header('Content-Length', str(len(body)))
                self.end_headers()
                self.wfile.write(body)
                return
            self.path = '/index.html'
        return super().do_GET()

    def end_headers(self):
        if self.path.split('?')[0].endswith('sitepay_sw.js'):
            self.send_header('Service-Worker-Allowed', '/')
        p = self.path
        if p.endswith(('index.html', 'flutter_bootstrap.js', 'manifest.json', 'flutter_service_worker.js', 'sitepay_sw.js', 'main.dart.js')) or p == '/':
            self.send_header('Cache-Control', 'no-cache')
        super().end_headers()

    def log_message(self, *a):
        pass


if __name__ == '__main__':
    http.server.ThreadingHTTPServer(('127.0.0.1', PORT), H).serve_forever()

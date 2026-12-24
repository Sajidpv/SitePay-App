#!/usr/bin/env python3
"""Post-build hardening of build/web (run by tool/build_web.sh).

1. Removes source maps (they would hand out readable Dart/JS structure).
2. Replaces `'unsafe-inline'` in script-src by the SHA-256 hashes of the page's inline <script>
   blocks, in index.html (meta CSP), _headers and .htaccess – so injected inline scripts never run.
   (style-src keeps 'unsafe-inline': Flutter sets inline styles.)
3. Adds extra isolation headers (CORP, X-Permitted-Cross-Domain-Policies).
usage: tool/harden_web.py build/web
"""
import base64, hashlib, os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else 'build/web'

# 1) source maps
removed = 0
for d, _, files in os.walk(root):
    for f in files:
        if f.endswith('.map'):
            os.remove(os.path.join(d, f)); removed += 1
# JS files must not point at a map any more
for f in ('main.dart.js', 'flutter.js', 'flutter_bootstrap.js'):
    p = os.path.join(root, f)
    if os.path.exists(p):
        s = open(p, encoding='utf-8').read()
        s2 = re.sub(r'\n?//# sourceMappingURL=\S+\s*$', '\n', s)
        if s2 != s: open(p, 'w', encoding='utf-8').write(s2)

# 2) CSP hashes
idx_path = os.path.join(root, 'index.html')
html = open(idx_path, encoding='utf-8').read()
inline = re.findall(r'<script(?![^>]*\bsrc=)[^>]*>(.*?)</script>', html, re.S)
hashes = ["'sha256-%s'" % base64.b64encode(hashlib.sha256(s.encode('utf-8')).digest()).decode() for s in inline if s.strip()]
if not hashes: sys.exit('harden_web: no inline scripts found – refusing to guess')
script_src = "script-src 'self' 'wasm-unsafe-eval' " + ' '.join(hashes)
pat = re.compile(r"script-src 'self' 'wasm-unsafe-eval' 'unsafe-inline'")
n = 0
for name in ('index.html', '_headers', '.htaccess'):
    p = os.path.join(root, name)
    if not os.path.exists(p): continue
    s = open(p, encoding='utf-8').read()
    s2, k = pat.subn(script_src, s)
    n += k
    if name == '_headers' and 'Cross-Origin-Resource-Policy' not in s2:
        s2 = s2.replace('  Cross-Origin-Opener-Policy: same-origin\n', '  Cross-Origin-Opener-Policy: same-origin\n  Cross-Origin-Resource-Policy: same-origin\n  X-Permitted-Cross-Domain-Policies: none\n')
    if name == '.htaccess' and 'Cross-Origin-Resource-Policy' not in s2:
        s2 = s2.replace('Header always set Cross-Origin-Opener-Policy "same-origin"', 'Header always set Cross-Origin-Opener-Policy "same-origin"\n  Header always set Cross-Origin-Resource-Policy "same-origin"\n  Header always set X-Permitted-Cross-Domain-Policies "none"')
    open(p, 'w', encoding='utf-8').write(s2)
assert n >= 1, 'CSP pattern not found'
print('harden_web: removed %d source map(s); %d inline script hash(es) written into %d CSP(s)' % (removed, len(hashes), n))

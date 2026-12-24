#!/usr/bin/env python3
"""Injects the precache list + content hash into build/web/sitepay_sw.js.

usage: python3 tool/gen_sw_manifest.py [build/web]
Run AFTER `flutter build web` (tool/build_web.sh does everything).
"""
import hashlib, json, os, re, sys

root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', 'build', 'web'))
sw = os.path.join(root, 'sitepay_sw.js')
src = open(sw, encoding='utf-8').read()
if '__SP_VERSION__' not in src:
    # re-run on an already generated file: start again from the template
    tpl = os.path.join(os.path.dirname(__file__), '..', 'web', 'sitepay_sw.js')
    src = open(tpl, encoding='utf-8').read()

SKIP_NAMES = {'sitepay_sw.js', 'flutter_service_worker.js', 'version.json', '.htaccess', '_headers', '_redirects', '.last_build_id', 'NOTICES', 'flutter.js.map'}
files = []
for d, _, names in os.walk(root):
    for n in names:
        p = os.path.join(d, n)
        rel = os.path.relpath(p, root).replace(os.sep, '/')
        if n in SKIP_NAMES or n.endswith('.map'):
            continue
        # canvaskit: only the variant Chromium loads is precached; other engines fetch theirs once
        # (cache-first at runtime). skwasm/wimp variants are only used by --wasm builds.
        if rel.startswith('canvaskit/') and not rel.startswith('canvaskit/chromium/'):
            continue
        if rel.endswith('.symbols'):
            continue
        files.append(rel)
files.sort()
if 'index.html' not in files or 'main.dart.js' not in files:
    sys.exit('index.html / main.dart.js missing: run flutter build web first')

h = hashlib.sha256()
for rel in files:
    h.update(rel.encode() + b'\0')
    h.update(open(os.path.join(root, rel), 'rb').read())
    h.update(b'\0')
h.update(src.encode())  # a change of the worker itself also changes the version
version = h.hexdigest()[:12]
out = src.replace('__SP_VERSION__', version).replace('/*__SP_PRECACHE__*/[]', json.dumps(files, indent=1))
open(sw, 'w', encoding='utf-8').write(out)
size = sum(os.path.getsize(os.path.join(root, f)) for f in files)
print(f'sitepay_sw.js: version {version}, {len(files)} files, {size/1e6:.1f} MB precached')

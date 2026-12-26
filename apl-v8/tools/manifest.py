#!/usr/bin/env python3
"""Generate a deterministic development bundle manifest after build.py."""
from pathlib import Path
import hashlib
import json
root = Path(__file__).resolve().parents[1]
bundle = root / 'dist/AnimePixelLegendsCore.dev.lua'
digest = lambda b: hashlib.sha256(b).hexdigest()
source = hashlib.sha256()
for p in sorted((root / 'src').rglob('*.lua')):
    source.update(p.relative_to(root).as_posix().encode() + b'\0' + p.read_bytes())
manifest = {
    'version': '8.0.0-phase6-dev',
    'channel': 'development',
    'baselineCommit': 'c7b67d3f48d6d3d1dc70aa563b1f9056555f85bf',
    'sourceSha256': source.hexdigest(),
    'bundle': bundle.name,
    'bundleSha256': digest(bundle.read_bytes()),
    'productionApproved': False
}
(root / 'dist/version-manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
print(json.dumps(manifest, indent=2))

#!/usr/bin/env python3
"""Conservative static checks for the active Lua module graph."""
from pathlib import Path
import re
root = Path(__file__).resolve().parents[1] / 'src'
sources = {'.'.join(p.relative_to(root).with_suffix('').parts): p.read_text()
           for p in root.rglob('*.lua')}
requires = re.compile(r'\brequire\("([a-zA-Z0-9_.]+)"\)')
visiting, done = set(), set()
def visit(name):
    if name in visiting:
        raise SystemExit(f'FAIL circular dependency: {name}')
    if name in done:
        return
    if name not in sources:
        raise SystemExit(f'FAIL missing dependency: {name}')
    visiting.add(name)
    for dep in requires.findall(sources[name]):
        visit(dep)
    visiting.remove(name)
    done.add(name)
visit('entry')
if done != set(sources):
    raise SystemExit(f'FAIL unreachable modules: {set(sources)-done}')
unused = []
for name, source in sources.items():
    for fn in re.findall(r'\blocal function\s+(\w+)\s*\(', source):
        if len(re.findall(r'\b'+re.escape(fn)+r'\b', source)) < 2:
            unused.append(f'{name}:{fn}')
if unused:
    raise SystemExit(f'FAIL possibly unused local functions: {unused}')
print(f'PASS dependency graph: {len(done)} reachable modules, no cycles or missing imports')
print('PASS named local function reference scan (lexical heuristic only)')

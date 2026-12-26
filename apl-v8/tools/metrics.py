#!/usr/bin/env python3
"""Lexical source metrics. Counts call sites, not live connections or workers."""
from pathlib import Path
import re,sys,json
root=Path(__file__).resolve().parents[1]
# Remove comments and quoted/long strings before counting Lua tokens.
token=re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'',re.S)
def measure(paths):
    result=dict(files=0,lines=0,bytes=0,functions=0,require_sites=0,connect_sites=0,task_spawn_defer_delay_sites=0)
    for p in paths:
        raw=p.read_bytes()
        s=raw.decode('utf-8')
        clean=token.sub(lambda m:'\n'*m.group().count('\n'),s)
        result['files']+=1
        result['lines']+=len(s.splitlines())
        result['bytes']+=len(raw)
        result['functions']+=len(re.findall(r'\bfunction\b',clean))
        result['require_sites']+=len(re.findall(r'\brequire\s*\(',clean))
        result['connect_sites']+=len(re.findall(r'[:.]Connect(?:Parallel)?\s*\(',clean))
        result['task_spawn_defer_delay_sites']+=len(re.findall(r'\btask\s*\.\s*(?:spawn|defer|delay)\s*\(',clean))
    return result
report={'v8_active_src':measure(sorted((root/'src').rglob('*.lua')))}
if len(sys.argv)>1: report['v7_baseline']=measure([Path(sys.argv[1])])
print(json.dumps(report,indent=2))

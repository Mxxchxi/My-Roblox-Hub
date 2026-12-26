#!/usr/bin/env python3
"""Run a Lua 5.4 file with the CLI or the system liblua fallback."""
from pathlib import Path
import ctypes as c
import os
import shutil
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
os.chdir(root)
if len(sys.argv) != 2:
    raise SystemExit("usage: python tools/run_lua.py path/to/file.lua")
path = Path(sys.argv[1]).resolve()
lua = shutil.which("lua5.4") or shutil.which("lua")
if lua:
    raise SystemExit(subprocess.run([lua, str(path)]).returncode)
lib = c.CDLL("liblua5.4.so.0")
lib.luaL_newstate.restype = c.c_void_p
lib.luaL_openlibs.argtypes = [c.c_void_p]
lib.luaL_loadfilex.argtypes = [c.c_void_p, c.c_char_p, c.c_char_p]
lib.lua_pcallk.argtypes = [c.c_void_p, c.c_int, c.c_int, c.c_int, c.c_ssize_t, c.c_void_p]
lib.lua_tolstring.argtypes = [c.c_void_p, c.c_int, c.c_void_p]
lib.lua_tolstring.restype = c.c_char_p
lib.lua_close.argtypes = [c.c_void_p]
state = lib.luaL_newstate()
if not state:
    raise SystemExit("cannot allocate Lua state")
try:
    lib.luaL_openlibs(state)
    err = lib.luaL_loadfilex(state, os.fsencode(path), b"t")
    if not err:
        err = lib.lua_pcallk(state, 0, 0, 0, 0, None)
    if err:
        raise SystemExit(lib.lua_tolstring(state, -1, None).decode())
finally:
    lib.lua_close(state)

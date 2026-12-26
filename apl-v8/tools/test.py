#!/usr/bin/env python3
"""Run portable Lua tests with lua, or liblua 5.4 where no CLI is installed."""
from pathlib import Path
import ctypes as c
import shutil
import subprocess
import os
root=Path(__file__).resolve().parents[1]
os.chdir(root)
lua=shutil.which('lua5.4') or shutil.which('lua')
if lua:
    for test in ['tests/test_core.lua','tests/test_play.lua','tests/test_summon.lua','tests/test_support.lua','tests/test_data.lua','tests/test_integration.lua','tests/test_runtime_validation.lua','tests/test_phase61.lua']:
        subprocess.run([lua,test],check=True)
else:
    lib=c.CDLL('liblua5.4.so.0')
    lib.luaL_newstate.restype=c.c_void_p
    lib.luaL_openlibs.argtypes=[c.c_void_p]
    lib.luaL_loadfilex.argtypes=[c.c_void_p,c.c_char_p,c.c_char_p]
    lib.lua_pcallk.argtypes=[c.c_void_p,c.c_int,c.c_int,c.c_int,c.c_ssize_t,c.c_void_p]
    lib.lua_tolstring.argtypes=[c.c_void_p,c.c_int,c.c_void_p]
    lib.lua_tolstring.restype=c.c_char_p
    lib.lua_close.argtypes=[c.c_void_p]
    for path in [*sorted(root.glob('src/**/*.lua')),root/'validation/RuntimeValidation.lua',root/'dist/AnimePixelLegendsCore.dev.lua',root/'tests/test_core.lua',root/'tests/test_play.lua',root/'tests/test_summon.lua',root/'tests/test_support.lua',root/'tests/test_data.lua',root/'tests/test_integration.lua',root/'tests/test_runtime_validation.lua',root/'tests/test_phase61.lua']:
        state=lib.luaL_newstate()
        try:
            lib.luaL_openlibs(state)
            err=lib.luaL_loadfilex(state,str(path).encode(),b't')
            if not err and path.name in ('test_core.lua','test_play.lua','test_summon.lua','test_support.lua','test_data.lua','test_integration.lua','test_runtime_validation.lua','test_phase61.lua'):
                err=lib.lua_pcallk(state,0,0,0,0,None)
            if err:
                raise SystemExit(lib.lua_tolstring(state,-1,None).decode())
        finally:
            lib.lua_close(state)
    print('PASS Lua 5.4 syntax and core tests')

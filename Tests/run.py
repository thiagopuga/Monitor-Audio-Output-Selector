"""Usa Lua do PATH ou o interpretador isolado da instalação do Hammerspoon."""
import ctypes as c
import os
from pathlib import Path
import shutil

os.chdir(Path(__file__).resolve().parents[1])
if lua := shutil.which("lua"):
    os.execl(lua, lua, "Tests/audio.lua")
lib = c.CDLL("/Applications/Hammerspoon.app/Contents/Frameworks/LuaSkin.framework/LuaSkin")
lib.luaL_newstate.restype = c.c_void_p
state = c.c_void_p(lib.luaL_newstate())
if not state:
    raise MemoryError
try:
    lib.luaL_openlibs(state)
    if lib.luaL_loadfilex(state, b"Tests/audio.lua", None) or lib.lua_pcallk(state, 0, 0, 0, 0, None):
        lib.lua_tolstring.restype = c.c_char_p
        raise SystemExit(lib.lua_tolstring(state, -1, None).decode())
finally:
    lib.lua_close(state)

# Run from anywhere; requires Python 3 and system Lua shared library.
import ctypes as C, ctypes.util, os, pathlib
root=pathlib.Path(__file__).resolve().parents[2]; os.chdir(root)
os.environ.pop("FGUI_LINE_HITS", None)  # full matrix in the normal regression run
# CI installs pinned Lupa; local environments can use the system Lua shared library.
try:
    from lupa import LuaRuntime
except ImportError:
    LuaRuntime=None
# (15.6) Files that moved from FantasyGlassUI/ to an optional pack are still found by their old path.
import sys; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from moved_files import PRELUDE as MOVED_PRELUDE  # noqa: E402
if LuaRuntime is not None:
    for path in sorted(pathlib.Path('tests/fgui_dev').glob('*.lua')):
        rt=LuaRuntime(unpack_returned_tuples=True); rt.execute(MOVED_PRELUDE); rt.execute(path.read_text(encoding='utf-8'))
    raise SystemExit(0)
lib=ctypes.util.find_library('lua5.4') or ctypes.util.find_library('lua5.3')
if not lib: raise SystemExit('Install Lua 5.4/5.3, or run the three .lua files with a Lua CLI from the repository root.')
l=C.CDLL(lib); l.luaL_newstate.restype=C.c_void_p; l.luaL_openlibs.argtypes=[C.c_void_p]; l.luaL_loadfilex.argtypes=[C.c_void_p,C.c_char_p,C.c_char_p]; l.luaL_loadstring.argtypes=[C.c_void_p,C.c_char_p]; l.lua_pcallk.argtypes=[C.c_void_p,C.c_int,C.c_int,C.c_int,C.c_longlong,C.c_void_p]; l.lua_tolstring.argtypes=[C.c_void_p,C.c_int,C.c_void_p]; l.lua_tolstring.restype=C.c_char_p; l.lua_close.argtypes=[C.c_void_p]
for path in sorted(pathlib.Path('tests/fgui_dev').glob('*.lua')):
    s=l.luaL_newstate(); l.luaL_openlibs(s)
    try:
        status=l.luaL_loadstring(s,MOVED_PRELUDE.encode()) or l.lua_pcallk(s,0,0,0,0,None)
        status=status or l.luaL_loadfilex(s,str(path).encode(),None) or l.lua_pcallk(s,0,0,0,0,None)
        if status: raise SystemExit(f'{path}: '+l.lua_tolstring(s,-1,None).decode(errors='replace'))
    finally: l.lua_close(s)

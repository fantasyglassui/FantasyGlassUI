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
MOVED_PRELUDE = r"""
local packs = { "FantasyGlassUI_Analytics", "FantasyGlassUI_Workbench", "FantasyGlassUI_Planner", "FantasyGlassUI_Gold" }
local o_open, o_loadfile, o_dofile = io.open, loadfile, dofile
local function remap(path)
    if type(path) ~= "string" then return path end
    local rest = path:match("^%.?/?FantasyGlassUI/([%w_]+%.lua)$")
    if not rest then return path end
    local f = o_open(path, "r")
    if f then f:close() return path end
    for _, pack in ipairs(packs) do
        local cand = pack .. "/" .. rest
        local g = o_open(cand, "r")
        if g then g:close() return cand end
    end
    return path
end
io.open = function(path, ...) return o_open(remap(path), ...) end
loadfile = function(path, ...) return o_loadfile(remap(path), ...) end
dofile = function(path, ...) return o_dofile(remap(path), ...) end
"""
if LuaRuntime is not None:
    for path in sorted(pathlib.Path('tests/fgui_dev').glob('*.lua')):
        rt=LuaRuntime(unpack_returned_tuples=True); rt.execute(MOVED_PRELUDE); rt.execute(path.read_text(encoding='utf-8'))
    raise SystemExit(0)
lib=ctypes.util.find_library('lua5.4') or ctypes.util.find_library('lua5.3')
if not lib: raise SystemExit('Install Lua 5.4/5.3, or run the three .lua files with a Lua CLI from the repository root.')
l=C.CDLL(lib); l.luaL_newstate.restype=C.c_void_p; l.luaL_openlibs.argtypes=[C.c_void_p]; l.luaL_loadfilex.argtypes=[C.c_void_p,C.c_char_p,C.c_char_p]; l.lua_pcallk.argtypes=[C.c_void_p,C.c_int,C.c_int,C.c_int,C.c_longlong,C.c_void_p]; l.lua_tolstring.argtypes=[C.c_void_p,C.c_int,C.c_void_p]; l.lua_tolstring.restype=C.c_char_p; l.lua_close.argtypes=[C.c_void_p]
for path in sorted(pathlib.Path('tests/fgui_dev').glob('*.lua')):
    s=l.luaL_newstate(); l.luaL_openlibs(s)
    try:
        status=l.luaL_loadfilex(s,str(path).encode(),None) or l.lua_pcallk(s,0,0,0,0,None)
        if status: raise SystemExit(f'{path}: '+l.lua_tolstring(s,-1,None).decode(errors='replace'))
    finally: l.lua_close(s)

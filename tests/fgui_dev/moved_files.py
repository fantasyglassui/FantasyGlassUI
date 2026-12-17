"""(15.6) Files that moved from FantasyGlassUI/ to an optional pack are still found by their old path.

PRELUDE is Lua run before each developer test (tests/fgui_dev/*.lua) by run.py, coverage_report.py and
runtime_dependencies.py: io.open, loadfile and dofile of "FantasyGlassUI/X.lua" fall back to the pack folder that holds
X.lua now. A test that loads a pack file must still do what the game does: load the core first, with the core's
namespace as the global FantasyGlassUI (the pack files read it from there).
"""
PRELUDE = r"""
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

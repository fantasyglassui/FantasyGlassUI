"""(16.2.2) The packs under a core that is not 16.x (17.0 Remastered: F.providers, and none of 16.x's functions): every pack file must stop
quietly at its first lines instead of failing with an error at each login."""
import glob
import os

from lupa import LuaRuntime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PACKS = ('Planner', 'Gold', 'Analytics', 'Workbench')


def test_every_pack_file_stays_quiet_under_another_core():
    lua = LuaRuntime(unpack_returned_tuples=True)
    run = lua.eval('''function(src, name)
        -- a core table like 17.0's: there, but with none of 16.x's functions; any other game name is an error
        local env = setmetatable({ FantasyGlassUI = { version = "17.0.0-rc.2.1", api = 1, settings = {}, providers = { register = function() end } }, type = type,
            math = math, string = string, table = table, pairs = pairs, ipairs = ipairs, select = select,
            tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, rawget = rawget, pcall = pcall },
            { __index = function(_, k) error("reached the game name " .. tostring(k) .. " under a 17.0 core", 2) end })
        env._G = env
        local f, e = load(src, "@" .. name, "t", env)
        if not f then return false, e end
        return pcall(f, "FantasyGlassUI_Pack", {})
    end''')
    failed = []
    for pack in PACKS:
        for path in sorted(glob.glob(os.path.join(ROOT, 'FantasyGlassUI_' + pack, '*.lua'))):
            res = run(open(path, encoding='utf-8').read(), os.path.relpath(path, ROOT))
            ok, err = (res[0], res[1] if len(res) > 1 else '') if isinstance(res, tuple) else (res, '')
            if not ok:
                failed.append('%s: %s' % (os.path.relpath(path, ROOT), str(err)[:120]))
    assert not failed, '\n'.join(failed)

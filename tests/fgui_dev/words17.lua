-- (17.0 in Fantasy Glass UI: words) The words added when 17.0 joined the add-on are in 17.0's translations in all eight
-- languages, and the key-binding names follow the player's language once those load.
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS words17: '..name) end
local registered
local F={api=1,version='x',text={},ui={},providers={register=function(_,_,t) registered=t end}}
function F.T(k) return F.text[k] or k end
function F.try(_,_,fn,...) return pcall(fn,...) end
_G.FantasyGlassUI17=F
assert(loadfile('FantasyGlassUI_Remastered_Locales/Languages.lua'))('FantasyGlassUI_Remastered_Locales',F)
local langs={'deDE','frFR','esES','itIT','ptBR','ruRU','koKR','zhCN'}
local added={'Saved data','Boss frames','Arena frames','These packs are from an older version and do not work with 17.0:',
    'Update them, or turn them off in the add-on list.','Your 16.2.1 theme became its closest design, %s.',
    'Open Fantasy Glass Hub','Preview HUD placement','Next choice','Press choice','Previous choice','Quick Comfort',
    'Focus visible text input','Accessibility setup'}
test('each added word is translated in all eight languages',function()
    for _,code in ipairs(langs) do
        local t=assert(registered[code],code)
        for _,k in ipairs(added) do
            assert(type(t[k])=='string' and t[k]~='' and t[k]~=k,code..': '..k)
        end
        assert(select(2,t['Your 16.2.1 theme became its closest design, %s.']:gsub('%%s',''))==1,code..': one %s')
    end
end)
test('the key-binding names are English first, then in the player\'s language',function()
    assert(loadfile('FantasyGlassUI_Remastered/Presentation/Navigation.lua'))('FantasyGlassUI_Remastered',F)
    assert(BINDING_NAME_FANTASYGLASSUI17_NAVNEXT=='Next choice' and BINDING_HEADER_FANTASYGLASSUI17=='Fantasy Glass UI 17.0')
    F.text=registered.deDE
    F.nameBindings()
    assert(BINDING_NAME_FANTASYGLASSUI17_NAVNEXT=='Nächste Auswahl')
    assert(BINDING_NAME_FANTASYGLASSUI17_WIZARD==registered.deDE['Accessibility setup'])
    F.text={}
end)
assert(n==2)

local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C,A=F.client,F.actionReadout
local B={}
F.bindings=B
function B.read(i)
    local cmd="ACTIONBUTTON"..i
    local slot=A.resolve(i,"Game buttons")
    local keys={}
    local ok,a,b=pcall(GetBindingKey,cmd)
    if ok then
        if not C.hidden(a) and F.clean(a,48) then keys[#keys+1]=a end
        if not C.hidden(b) and F.clean(b,48) then keys[#keys+1]=b end
    end
    return {cmd=cmd,keys=table.concat(keys,"  /  "),slot=slot}
end
function B.check(input,i)
    if C.hidden(input) or not F.clean(input,48) or not input:match("^[a-zA-Z0-9%-]+$") then return "Enter a key name such as SHIFT-2." end
    local key=input:upper()
    local owner=C.get(GetBindingAction,key)
    if owner=="" then return key.."   /   No standard assignment reported" end
    if not F.clean(owner,96) then return "Assignment unavailable." end
    if owner=="ACTIONBUTTON"..i then return key.."   /   Matches button "..i end
    return key.."   /   In use by "..owner
end
-- Deliberately restricted to the native editor. No key capture or rebinding.
function B.open()
    if C.locked() then return "Open the editor outside combat." end
    -- (17.0 in Fantasy Glass UI: Forever has no KeyBindingFrame; the game menu opens Key Bindings)
    return "Use the game menu to open Key Bindings."
end

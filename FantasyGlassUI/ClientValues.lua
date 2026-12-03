local _, ns = ...

-- Secret values: in combat this client hides health, threat etc. from addons.
-- A secret value may be handed to SetValue/SetText but never compared or used in math.
function ns:IsSecret(v)
    if type(issecretvalue) == "function" then
        local ok, hidden = pcall(issecretvalue, v)
        if not ok or hidden ~= false then return true end
    end
    if type(v) == "table" and type(issecrettable) == "function" then
        local ok, hidden = pcall(issecrettable, v)
        if not ok or hidden ~= false then return true end
    end
    return false
end
-- WoW Forever stops add-ons messaging other players (add-on messages and chat) inside instances.
function ns:MessagingLocked()
    local fn = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
    if type(fn) ~= 'function' then return true end
    local ok, locked = pcall(fn)
    if not ok or ns:IsSecret(locked) or type(locked) ~= 'boolean' then return true end
    return locked
end
-- The same, said to the player when something they asked for could not be sent. True when locked.
function ns:SayMessagingLocked()
    if not ns:MessagingLocked() then return false end
    ns:Print("WoW Forever does not let add-ons send messages to other players here. Try again outside the instance.")
    return true
end
-- Is this value plainly equal to that one? In combat the game hands add-ons values they may hold but
-- not look at, and comparing one of those is an error - even after a pcall that fetched it. So anything
-- the game returns about a unit, a spell or an item is compared through here: a hidden value is
-- simply "not equal".
function ns.Is(v, want)
    if ns:IsSecret(v) or ns:IsSecret(want) then return false end
    return v == want
end
-- Is this plainly a "yes"? A hidden yes/no cannot even be tested ("if afk then" is an error when the
-- game is hiding afk), so an answer from the game about a unit is tested through here: hidden is "no".
function ns.Yes(v)
    if ns:IsSecret(v) then return false end
    return v and true or false
end

-- (14.0) A region's draw layer as plain words, or nil: the game can hide it (a secret string) on its own windows in an
-- encounter, and comparing a hidden one stops the code.
function ns.DrawLayer(r)
    if type(r) ~= "table" or not r.GetDrawLayer then return nil end
    local ok, layer = pcall(r.GetDrawLayer, r)
    if not ok or ns:IsSecret(layer) or type(layer) ~= "string" then return nil end
    return layer
end

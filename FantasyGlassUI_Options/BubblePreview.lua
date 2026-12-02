-- Part of Fantasy Glass UI's options (see FeaturesPage.lua for how this folder is loaded).
-- (14.0, bubble ideas 120 and 121) In Chat's settings: a chat bubble the add-on draws itself, in the look your
-- bubbles have right now, and a "Test bubble" button that walks through the kinds of line (a say, a yell, an emote,
-- a boss's yell, a friend...). The bubble is made and styled by ChatBubbles.lua's own code (ns:BubblePreview,
-- ns:BubbleTest), so a switch or a theme you change shows here at once. Nothing is said in chat.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.FeatureExtras) ~= "table" then return end

ns.FeatureExtras.bubblePreview = function(parent)
    local H = 150
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(736, H)
    local title = f:CreateFontString(nil, "OVERLAY")
    ns:Font(title, 12, true)
    title:SetPoint("TOPLEFT", 0, 0)
    title:SetText(ns:Tr("Bubble preview"))
    ns:Paint(title, "SetTextColor", "@accent")
    local note = f:CreateFontString(nil, "OVERLAY")
    ns:Font(note, 11)
    note:SetPoint("TOPLEFT", 0, -52)
    note:SetWidth(150)
    if note.SetJustifyH then note:SetJustifyH("LEFT") end
    ns:Paint(note, "SetTextColor", "dim")
    f.note = note
    local function Bubble()                                  -- (made when the chat bubbles are on; they may be switched on later)
        if not f.bubble and ns.BubblePreview then
            f.bubble = ns:BubblePreview(f)
            f.bubble:SetPoint("CENTER", f, "TOPLEFT", 400, -78)
        end
        return f.bubble
    end
    local function Show(i)
        local b = Bubble()
        if not b then note:SetText(ns:Tr("Switch on Chat bubbles to see one here.")) return end
        local label = ns:BubbleTest(b, i)
        note:SetText(label or "")
    end
    f.button = ns:CreateButton(f, "Test bubble", 130, 22, function() Show(nil) end)
    f.button:SetPoint("TOPLEFT", 0, -22)
    f.Refresh = function()                                   -- the same sample again, in the look as it is now
        local b = Bubble()
        Show(b and tonumber(b.suiSample) or 1)
        f.button:SetShown(b ~= nil)
    end
    local since = 0
    f:SetScript("OnUpdate", function(_, dt)                  -- (only while this section is open)
        since = since + (tonumber(dt) or 0)
        if since < 0.25 then return end
        since = 0
        if f.bubble and ns.BubbleKeep then ns:BubbleKeep(f.bubble) end
    end)
    return f, H
end

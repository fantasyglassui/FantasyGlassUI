local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.exchange=B
local p
local groups={"Appearance","Portraits","Placement"}
-- (17.0 in Fantasy Glass UI: share your setup) a whole-profile code (FG17P1, Configuration/Share.lua) holds every setting:
-- its third filter is all the rest, not placement alone
local profileGroups={"Appearance","Portraits","Everything else"}
local function whole(code) return type(code)=="string" and code:match("^%s*FG17P")~=nil end
local function format(v)
    if type(v)=="boolean" then return T(v and "On" or "Off") end
    return T(tostring(v))
end
local function draw(reason)
    local list=B.preview and B.preview.changes or {}
    local total=math.max(1,math.ceil(#list/6))
    B.page=math.max(1,math.min(B.page,total))
    for i,b in ipairs(p.filters) do
        b:highlight(B.include[i])
        b.caption:SetText(T((whole(B.code or p.input:GetText()) and profileGroups or groups)[i]).."    /    "..format(B.include[i]))
    end
    for i,row in ipairs(p.rows) do
        local change=list[(B.page-1)*6+i]
        row.field:SetText(change and T(S.fields[change.id].label) or "")
        row.prior:SetText(change and format(change.before) or "")
        row.after:SetText(change and format(change.after) or "")
    end
    p.page:SetText(B.page.." / "..total)
    if B.page>1 then p.prev:Show() else p.prev:Hide() end
    if B.page<total then p.next:Show() else p.next:Hide() end
    if #list>0 then p.review:Show() else p.review:Hide() end
    p.note:SetText(reason or (B.preview and (T("Selected changes").."    /    "..#list) or T("Paste a design to preview changes.")))
end
local function clear(reason)
    B.preview,B.base,B.code,B.page=nil,nil,nil,1
    draw(reason)
end
local function current(base)
    local draft=W.hub.draft
    if F.safe or not F.writable or C.locked() or F.character~=C.character()
        or draft.character~=F.character or draft.revision~=F.revision then return false end
    if base then
        if base.character~=draft.character or base.revision~=draft.revision then return false end
        for _,d in ipairs(S.ordered) do if base.values[d.id]~=draft.values[d.id] then return false end end
    end
    return true
end
local function preview()
    p.input:ClearFocus()
    if not current() then return clear(T("Draft changed. Preview again.")) end
    B.base=F.copy(W.hub.draft)
    B.code=p.input:GetText()
    local result,why=(whole(B.code) and S.profilePreview or S.designPreview)(B.code,B.base,B.include)
    if not result then return clear(T(why)) end
    B.preview,B.page=result,1
    draw()
end
local function filter(b)
    B.include[b.index]=not B.include[b.index]
    if B.preview then preview() else draw() end
end
local function stage()
    if not B.preview or #B.preview.changes==0 then return end
    if p.input:GetText()~=B.code or not current(B.base) then return clear(T("Draft changed. Preview again.")) end
    W.hub.draft.values=B.preview.draft.values
    W.back("Review")
end
function B.copyWhole()
    p.input:SetText(S.exportProfile())
    clear(T("Select and copy the code."))
    p.input:SetFocus() p.input:HighlightText()
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,458,T("Design exchange"),"masthead")
    p.copy=U.button(p,300,16,262,44,T("Copy saved design"),function()
        p.input:SetText(S.export())
        clear(T("Select and copy the code."))
        p.input:SetFocus() p.input:HighlightText()
    end)
    -- (17.0 in Fantasy Glass UI: share your setup) every setting of the saved profile, one code
    p.whole=U.button(p,574,16,262,44,T("Copy whole profile"),B.copyWhole)
    p.whole.helpText=T("Your whole saved 17.0 profile as one code, to share. Your role links stay yours.")
    p.clear=U.button(p,848,16,120,44,T("Clear"),function() p.input:SetText("") p.input:ClearFocus() clear() end)
    p.back=U.button(p,980,16,132,44,T("Home"),function() W.back("Home") end)
    U.rect(p,24,87,830,50,{.012,.025,.044})
    p.input=U.box(p,36,87,806,50,"EditBox")
    p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(S.SHARE_CAP)   -- (17.0 in Fantasy Glass UI: share your setup) a whole profile's code
    p.input:SetScript("OnEnterPressed",preview)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() self:SetText("") clear() end)
    p.input:SetScript("OnTextChanged",function() if B.preview then clear() end end)
    p.preview=U.button(p,867,87,245,50,T("Preview"),preview)
    p.filters={}
    for i=1,3 do
        local b=U.button(p,24+(i-1)*368,157,352,48,"",filter)
        b.index=i p.filters[i]=b
    end
    U.label(p,42,220,414,40,T("Setting"),"copy",muted)
    U.label(p,466,220,308,40,T("Current draft"),"copy",muted,"CENTER")
    U.label(p,788,220,308,40,T("Shared design"),"copy",amber,"CENTER")
    p.rows={}
    for i=1,6 do
        local y=265+(i-1)*48
        if i%2==1 then U.rect(p,24,y,1088,47,{.012,.025,.044},"BORDER") end
        p.rows[i]={field=U.label(p,42,y,414,47,"","entry"),prior=U.label(p,466,y,308,47,"","copy",muted,"CENTER"),
            after=U.label(p,788,y,308,47,"","copy",nil,"CENTER")}
    end
    p.note=U.label(p,26,563,1084,41,"","copy",muted)
    p.prev=U.button(p,24,612,204,52,T("Previous"),function() B.page=B.page-1 draw() end)
    p.page=U.label(p,240,612,100,52,"","copy",nil,"CENTER")
    p.next=U.button(p,352,612,204,52,T("Next"),function() B.page=B.page+1 draw() end)
    p.review=U.button(p,720,612,392,52,T("Review"),stage)
end
function B.open(hub,arg)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.include={true,true,true}
    clear()
    -- (17.0 in Fantasy Glass UI: share your setup) /fgui share: the code, ready to copy; /fgui import <code>: its preview
    if arg=="profile" then B.copyWhole()
    elseif type(arg)=="string" and arg:match("^%s*FG17") then p.input:SetText(arg) preview() end
end
function B.release()
    p.input:ClearFocus() p.input:SetText("") clear()
end

local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.styleReview=B
local D,A=F.store,F.framePresets
local p,draw
local function refresh()
    local db=D.root.unitPresets
    if db~=nil and not A.validateEntries(db,"unitPresets") then
        B.names,B.ref=nil,nil
        return
    end
    B.names,B.ref={},db
    for key in pairs(db or {}) do B.names[#B.names+1]=key end
    table.sort(B.names)
end
local function show(code,name)
    local v,scope=A.decode(code)
    if not v then p.info:SetText("Invalid frame code. Keep the full prefix and suffix.") return end
    local d=W.hub.draft
    B.scope,B.code,B.fields,B.selected,B.title=scope,code,v,{},name
    B.diff,B.page={},1
    for _,entry in ipairs(S.ordered) do
        local k=entry.id
        if v[k]~=nil and v[k]~=d.values[k] then
            B.diff[#B.diff+1]=k
            B.selected[k]=true
        end
    end
    p.input:ClearFocus() p.input:SetText(code)
    draw()
end
local function draft()
    B.index=0
    show(A.encode(B.scope,W.hub.draft.values,true),T("Draft"))
end
local function browse()
    if not B.names or D.root.unitPresets~=B.ref then p.info:SetText("Library changed or unavailable. Reopen the view.") return end
    if #B.names==0 then p.info:SetText("Save a named preset or paste a code and choose Inspect.") return end
    B.index=B.index%#B.names+1
    local key=B.names[B.index]
    show(B.ref[key],key)
end
local function current()
    if p.input:GetText()~=B.code then p.info:SetText("Choose Inspect to review the edited code first.") return end
    return true
end
local function save()
    if not current() then return end
    local name=p.name:GetText():match("^%s*(.-)%s*$")
    if F.safe or C.locked() or not B.names or D.root.unitPresets~=B.ref then p.info:SetText("Library unavailable or changed. Reopen outside recovery.") return end
    if not F.clean(name,40) then p.info:SetText("Enter a new name of up to 40 bytes.") return end
    if B.ref and not A.validateEntries(B.ref,"unitPresets") then p.info:SetText("Library unavailable. Existing records preserved.") return end
    local db=F.copy(B.ref or {})
    local key=B.scope.."/"..name
    if db[key] then p.info:SetText("That name already exists. Choose another.") return end
    local n=0
    for k in pairs(db) do if k:match("^"..B.scope.."/") then n=n+1 end end
    if n>=40 then p.info:SetText("The library already has 40 presets of this type.") return end
    db[key]=B.code
    if not A.validateEntries(db,"unitPresets") then p.info:SetText("Preset library unavailable.") return end
    local ok,why=D.putLibrary("unitPresets",db,B.ref)
    if not ok then p.info:SetText(why) return end
    refresh() B.index=0 p.name:ClearFocus() p.name:SetText("")
    draw() p.info:SetText(T("Saved").."   /   "..key.."     ·     Complete code saved. Active settings untouched.")
end
draw=function()
    local d=W.hub.draft
    p.scope.caption:SetText(T(B.scope=="units" and "Units" or "Groups"))
    p.library.caption:SetText(T("Library").."    "..(B.names and #B.names or "—"))
    p.title:SetText(B.title.."    /    "..B.code:sub(1,6).."     ·     "..#B.code.." / 160")
    local n=0
    for _,k in ipairs(B.diff) do if B.selected[k] then n=n+1 end end
    p.count:SetText(T("Selected").."   "..n.." / "..#B.diff)
    p.all.caption:SetText(T(n==#B.diff and "Clear selection" or "Select all"))
    B.all=n==#B.diff
    if #B.diff>6 then p.more.caption:SetText(T("Next").."   "..B.page.." / "..math.ceil(#B.diff/6)) p.more:Show() else p.more:Hide() end
    for i,b in ipairs(p.rows) do
        local k=B.diff[(B.page-1)*6+i]
        b.key=k
        if k then
            b.label:SetText(T(S.fields[k].label))
            b.from:SetText(T(S.display(k,d.values[k])))
            b.to:SetText(T(S.display(k,B.fields[k])))
            b.state:SetText(T(B.selected[k] and "Use" or "Keep"))
            b:highlight(B.selected[k]) b:Show()
        else b:Hide() end
    end
    if #B.diff==0 then p.empty:Show() p.all:Hide() p.review:Hide() else p.empty:Hide() p.all:Show() p.review:Show() end
    p.info:SetText("Save and Copy use the entire inspected code. Review stages only selected rows. Codes omit personal spell IDs, hourly goals and comfort settings.")
end
local function build()
    p=U.panel(1144,714) B.panel=p
    F.art.heading(p,336,T("Frame presets"),"masthead")
    p.scope=U.button(p,353,16,151,44,"",function() B.scope=B.scope=="units" and "groups" or "units" draft() end)
    p.draft=U.button(p,516,16,137,44,T("Draft"),draft)
    p.library=U.button(p,665,16,197,44,"",browse)
    p.all=U.button(p,874,16,246,44,"",function() for _,k in ipairs(B.diff) do B.selected[k]=not B.all end draw() end)
    p.title=U.label(p,24,76,781,42,"","subhead")
    p.count=U.label(p,820,76,300,42,"","entry",amber,"RIGHT")
    U.rect(p,24,124,786,45,{.01,.02,.04})
    p.input=U.box(p,35,124,763,45,"EditBox")
    p.input:SetMaxLetters(256) p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false)
    local function inspect() show(p.input:GetText(),T("Import")) end
    p.input:SetScript("OnEnterPressed",inspect)
    p.input:SetScript("OnEscapePressed",function(self) self:SetText(B.code) self:ClearFocus() end)
    p.inspect=U.button(p,821,124,145,45,T("Inspect"),inspect)
    p.copy=U.button(p,977,124,143,45,T("Copy"),function()
        if current() then p.input:SetFocus() p.input:HighlightText() p.info:SetText("Use Ctrl+C to copy the full code. Nothing is sent.") end
    end)
    for i,k in ipairs({"Setting","Draft","Preset","Action"}) do U.label(p,40+(i-1)*284,178,231,35,T(k),"copy",muted) end
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,218+(i-1)*51,1096,45,"",function(self) B.selected[self.key]=not B.selected[self.key] draw() end)
        for j,k in ipairs({"label","from","to","state"}) do b[k]=U.label(b,16+(j-1)*284,0,j==4 and 204 or 266,45,"","copy",j==3 and amber or nil) end
        p.rows[i]=b
    end
    p.empty=U.label(p,49,258,1028,167,"This preset matches the current draft. Choose Library to cycle saved presets, or paste a code and choose Inspect to compare its fields.","subhead",muted,"CENTER")
    U.rect(p,24,539,344,46,{.01,.02,.04})
    p.name=U.box(p,36,539,320,46,"EditBox")
    p.name:SetMaxLetters(64) p.name:SetFontObject(GameFontHighlight) p.name:SetAutoFocus(false)
    p.name:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.save=U.button(p,380,539,199,46,T("Save as new"),save)
    p.more=U.button(p,922,539,198,46,"",function() B.page=B.page%math.ceil(#B.diff/6)+1 draw() end)
    p.info=U.label(p,24,594,1078,45,"","lead",muted)
    p.cancel=U.button(p,24,649,169,44,T("Cancel"),function() W.back("Studio") end)
    p.review=U.button(p,897,649,223,44,T("Review"),function()
        if not current() then return end
        for _,k in ipairs(B.diff) do if B.selected[k] then S.edit(W.hub.draft,k,B.fields[k]) end end
        W.back("Review")
    end)
end
function B.open(hub,args)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.scope=args=="groups" and "groups" or "units" refresh() draft()
end
function B.release()
    for _,t in ipairs({p.input,p.name}) do t:ClearFocus() t:SetText("") end
    B.selected,B.ref,B.names,B.fields,B.code,B.diff=nil,nil,nil,nil,nil,nil
end

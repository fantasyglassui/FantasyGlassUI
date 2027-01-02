local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.layerView=B
local A=F.collections
local p,draw
local function update()
    B.plan=nil
    draw()
end
local function choose()
    if not B.snap or #B.snap.names==0 then return end
    B.index=B.index%#B.snap.names+1
    B.op,B.name="join",B.snap.names[B.index] update()
end
local function create()
    if not B.snap then return end
    B.plan=nil
    local name=p.input:GetText():match("^%s*(.-)%s*$")
    if not F.clean(name,40) or B.snap.groups[name] then
        draw() p.note:SetText("Enter a new, unique name up to 40 bytes.") return
    end
    B.op,B.name="create",name p.input:ClearFocus() update()
end
local function review()
    if not B.snap then return end
    local d=W.hub.draft
    if #S.changed(d)>0 or d.revision~=F.revision or C.locked() then
        update() p.note:SetText("Leave combat and apply or discard any settings draft first.") return
    end
    if B.plan then
        local ok,why=A.confirmLayers(B.plan)
        if not ok then update() p.note:SetText(why) return end
        W.hub.draft=S.begin()
        B.open(W.hub) p.note:SetText(T("Saved").."   /   "..why)
    else
        local why
        B.plan,why=A.layerPlan(B.snap,B.op,B.name,B.own)
        draw()
        if not B.plan then p.note:SetText(why) end
    end
end
draw=function()
    local s=B.snap
    p.review.caption:SetText(T(B.plan and "Confirm" or "Review"))
    p.review:highlight(B.plan~=nil)
    p.source:SetText(T("Current").."    /    "..(s and s.linked or T("Personal")))
    p.choose.caption:SetText(B.name or T("Select collection"))
    if s and s.linked then p.leave:Show() else p.leave:Hide() end
    local shared=s and (B.op=="create" and s.values or B.name and s.groups[B.name])
    local changes=0
    for i,b in ipairs(p.rows) do
        if s then
            local k=s.fields[i]
            local old=s.values[k]
            local keep=B.own[k] or not shared
            local after=keep and old or shared[k]
            if after~=old then changes=changes+1 end
            b.field:SetText(T(S.fields[k].label))
            b.now:SetText(T(S.display(k,old)))
            b.group:SetText(shared and T(S.display(k,shared[k])) or "—")
            b.kind:SetText(T(keep and "Personal" or "Follow"))
            b.result:SetText(T(S.display(k,after)))
            b:highlight(shared and B.own[k] or false) b:Show()
        else b:Hide() end
    end
    if not s then p.note:SetText("Unreadable collection data preserved.") return end
    local action=B.op=="detach" and T("Detach") or B.op=="create" and T("Create") or T("Link")
    p.note:SetText(B.plan and (action.."    /    "..(B.name or s.linked).."    ·    "..changes.." changed values. Confirm saves only this character's link and appearance.") or
        B.op=="detach" and "Detach keeps all five current values. Review to continue." or
        "Select a row to keep its current value or follow the collection. Use Create to preview a new collection from the current look.")
end
local function build()
    p=U.panel(1140,668) B.panel=p
    F.art.heading(p,404,T("Collection layers"),"masthead")
    p.source=U.label(p,438,16,503,44,"","entry",muted,"RIGHT")
    p.cancel=U.button(p,968,16,148,44,T("Cancel"),function() W.back("Home") end)
    p.choose=U.button(p,24,85,347,48,"",choose)
    p.choose.helpText="Cycle through existing collections."
    U.rect(p,385,85,323,48,{.014,.024,.043})
    p.input=U.box(p,398,85,297,48,"EditBox")
    p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false) p.input:SetMaxLetters(40)
    p.input:SetScript("OnEnterPressed",create)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.input:SetScript("OnTextChanged",function()
        if B.plan or B.op=="create" then B.op,B.name=nil,nil update() end
    end)
    p.create=U.button(p,721,85,182,48,T("Create"),create)
    p.leave=U.button(p,915,85,201,48,T("Detach"),function()
        B.name,B.op=nil,"detach" update()
    end)
    local cols={{"Setting",17,211,"field"},{"Current",239,214,"now"},{"Shared",463,214,"group"},{"Source",688,144,"kind"},{"Result",845,230,"result"}}
    for _,c in ipairs(cols) do U.label(p,24+c[2],148,c[3],40,T(c[1]),"copy",muted) end
    p.rows={}
    for i=1,5 do
        local b=U.button(p,24,192+(i-1)*65,1092,57,"",function(self)
            if not B.name then return end
            local k=B.snap.fields[self.i] B.own[k]=not B.own[k] or nil update()
        end)
        b.i=i
        for _,c in ipairs(cols) do b[c[4]]=U.label(b,c[2],0,c[3],57,"","copy",c[4]=="result" and amber or nil) end
        p.rows[i]=b
    end
    p.note=U.label(p,26,526,1080,58,"","entry",muted)
    p.follow=U.button(p,24,598,215,46,T("Follow all"),function() B.own={} update() end)
    p.review=U.button(p,866,598,250,46,"",review)
end
function B.open(hub)
    if not p then build() end
    B.snap=A.snapshot()
    B.index,B.own=0,B.snap and F.copy(B.snap.own) or {}
    B.name=B.snap and (B.snap.linked or B.snap.names[1])
    B.op=B.name and "join" or nil
    if B.name then for i,name in ipairs(B.snap.names) do if name==B.name then B.index=i end end end
    B.plan=nil p.input:SetText("")
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) draw()
end
function B.release()
    B.snap,B.plan,B.own,B.op,B.name=nil,nil,nil,nil,nil
    p.input:ClearFocus() p.input:SetText("")
end

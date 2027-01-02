local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.handoff=B
local D=F.store
local p,draw,refresh
local function selectRecord(index)
    B.index,B.page,B.picks=index,1,{}
    draw()
end
local function selectAll()
    local v=B.records[B.index].view
    if not v then return end
    for _,k in ipairs(v.diff) do B.picks[k]=not B.all end
    draw()
end
local function review()
    local d,why=D.stageAppearance(B.records[B.index].view,B.picks,W.hub.draft)
    if not d then p.info:SetText(why) return end
    W.hub.draft=d W.back("Review")
end
draw=function()
    local record=B.records[B.index]
    local v=record.view
    for i,b in ipairs(p.sources) do
        local index=B.first+i-1
        local r=B.records[index]
        if r then
            b.index=index b.title:SetText(T("Saved data").." "..r.version)   -- (17.0 in Fantasy Glass UI: saved-data numbers, no alpha build names)
            b.state:SetText(T(r.status)) b:highlight(index==B.index) b:Show()
        else b:Hide() end
    end
    p.next.caption:SetText(T("Next").."   "..math.ceil(B.first/6).." / "..math.ceil(#B.records/6))
    if #B.records>6 then p.next:Show() else p.next:Hide() end
    local n=0
    for _,value in pairs(B.picks) do if value then n=n+1 end end
    B.all=v and n==#v.diff
    if v and #v.diff>0 then
        p.all.caption:SetText(T(B.all and "Clear selection" or "Select all")) p.all:Show()
    else p.all:Hide() end
    if n>0 then p.review:Show() else p.review:Hide() end
    if v and #v.diff>6 then p.more.caption:SetText(T("Next").."    "..B.page.." / "..math.ceil(#v.diff/6)) p.more:Show() else p.more:Hide() end
    p.title:SetText(T("Saved data").." "..record.version.."   /   "..T(record.status)..(v and "     ·     r"..v.rev.."     ·     "..T("Selected").."   "..n.." / "..#v.diff or ""))
    for i,b in ipairs(p.rows) do
        local k=v and v.diff[(B.page-1)*6+i]
        if k then
            b.key=k b.label:SetText(T(S.fields[k].label))
            b.before:SetText(T(S.display(k,W.hub.draft.values[k])))
            b.after:SetText(T(S.display(k,v.values[k])))
            b.mark:SetText(B.picks[k] and "+" or "—")
            b:highlight(B.picks[k]) b:Show()
        else b:Hide() end
    end
    p.empty:SetText(not v and "No readable saved appearance for this character in this version." or #v.diff==0 and "No differences in the available appearance fields." or "")
    p.info:SetText("Select earlier values to stage them. Unselected fields, personal data and older stores stay untouched. Pack versions above refer to loaded character records.")
end
refresh=function()
    B.records={}
    for version=D.schema,1,-1 do
        local view,status=D.appearance(version,W.hub.draft.values)
        if status~="Absent" or version==D.schema then B.records[#B.records+1]={version=version,view=view,status=status} end
    end
    for i,key in ipairs(P.names) do
        local version,status=P.origin(key)
        p.packs[i]:SetText(T(key).."   /   "..(version and "A"..version.."   " or "")..T(status))
    end
    B.first=1
    local index=1
    for i,r in ipairs(B.records) do if r.view and r.version<D.schema then index=i break end end
    B.first=math.floor((index-1)/6)*6+1 selectRecord(index)
end
local function build()
    p=U.panel(1152,700) B.panel=p
    F.art.heading(p,383,T("Upgrade review"),"masthead")
    p.refresh=U.button(p,431,16,166,44,T("Refresh"),refresh)
    p.all=U.button(p,608,16,235,44,"",selectAll)
    p.cancel=U.button(p,856,16,126,44,T("Cancel"),function() W.back("Home") end)
    p.checks=U.button(p,993,16,135,44,T("Checks"),function() W.open(W.hub,F.preflight) end)
    U.label(p,24,83,291,42,T("Settings source"),"subhead",muted)
    p.title=U.label(p,362,83,754,42,"","subhead",amber)
    p.sources,p.rows,p.packs={},{},{}
    U.label(p,365,128,274,32,T("Setting"),"lead",muted)
    U.label(p,654,128,186,32,T("Draft"),"lead",muted)
    U.label(p,873,128,195,32,T("Saved"),"lead",muted)
    for i=1,6 do
        local b=U.button(p,24,139+(i-1)*52,304,46,"",function(self) selectRecord(self.index) end)
        b.title=U.label(b,12,0,100,46,"","lead")
        b.state=U.label(b,115,0,175,46,"","lead",muted,"RIGHT")
        p.sources[i]=b
        local c=U.button(p,350,169+(i-1)*47,778,42,"",function(self) B.picks[self.key]=not B.picks[self.key] draw() end)
        c.label=U.label(c,14,0,273,42,"","copy")
        c.before=U.label(c,304,0,203,42,"","copy",muted)
        c.after=U.label(c,523,0,195,42,"","copy")
        c.mark=U.label(c,728,0,37,42,"","subhead",amber,"CENTER")
        p.rows[i]=c
    end
    p.empty=U.label(p,364,215,740,129,"","entry",muted,"CENTER")
    p.next=U.button(p,24,463,154,43,"",function()
        B.first=B.first+6 if B.first>#B.records then B.first=1 end selectRecord(B.first)
    end)
    p.more=U.button(p,350,463,180,43,"",function() B.page=B.page%math.ceil(#B.records[B.index].view.diff/6)+1 draw() end)
    p.review=U.button(p,889,463,239,43,T("Review"),review)
    for i=1,4 do
        local x=24+(i-1)*279
        U.rect(p,x,529,267,59,{.016,.031,.059})
        p.packs[i]=U.label(p,x+8,529,251,59,"","lead",nil,"CENTER")
    end
    p.info=U.label(p,25,606,1090,66,"","copy",muted)
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) refresh()
end
function B.release() B.records,B.picks=nil,nil end

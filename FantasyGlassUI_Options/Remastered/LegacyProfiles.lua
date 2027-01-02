local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.legacyProfiles=B
local p,draw,load
local groups={"Comfort","Visual design","Placement","Group","Adaptations","Approximate"}
local function preview()
    p.review:Hide() p.selected:SetText("") p.design:SetText("")
    for _,b in ipairs(p.groups) do b.value:SetText("") end
    local r=B.selected
    if not r then p.note:SetText(B.reason or "No supported profiles. Use Migration for an exported profile or layout.") return end
    local report,why=F.legacy.read(nil,true,r)
    if not report then p.note:SetText(why) return end
    p.selected:SetText(r.name)
    p.design:SetText((report.groups[2].design or "—").."    /    "..T(r.linked and "Linked profile" or "Named profile"))
    local n=0
    for i,b in ipairs(p.groups) do
        local length=0
        for _ in pairs(i==6 and report.offers or report.groups[i]) do length=length+1 end
        b.value:SetText(tostring(length))
        n=n+length
    end
    if n>0 then p.review:Show() end
    p.note:SetText(n==0 and "No transferable settings. The original profile remains unchanged." or
        (#report.notes>0 and report.notes[1] or "Only supported preferences can be selected. No account links or gameplay records are copied."))
end
draw=function()
    local n=#B.list
    local pages=math.max(1,math.ceil(n/7))
    p.page:SetText(B.page.." / "..pages)
    p.heading:SetText(T("Profiles").."    "..n.."     /     "..T("Skipped").."    "..(B.invalid or 0))
    if B.page>1 then p.prev:Show() else p.prev:Hide() end
    if B.page<pages then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=B.list[(B.page-1)*7+i]
        b.item=r
        if r then
            b.title:SetText(r.name) b.tag:SetText(r.linked and T("Linked") or "")
            b:highlight(r==B.selected) b:Show()
        else b.title:SetText("") b:Hide() end
    end
    preview()
end
local function page(index)
    B.page=index B.selected=B.list[(index-1)*7+1] draw()
end
load=function()
    B.list,B.reason,B.invalid=F.legacy.profiles()
    B.list=B.list or {}
    page(1)
end
local function build()
    p=U.panel(1096,680) B.panel=p
    F.art.heading(p,469,T("Legacy profiles"),"masthead")
    p.migration=U.button(p,521,16,206,44,T("Migration"),function() W.open(W.hub,F.migration) end)
    p.refresh=U.button(p,739,16,162,44,T("Refresh"),load)
    p.back=U.button(p,913,16,159,44,T("Back"),function() W.back("Home") end)
    p.heading=U.label(p,24,89,461,44,"","section")
    p.selected=U.label(p,531,89,538,44,"","banner")
    p.design=U.label(p,531,136,538,40,"","entry",amber)
    p.rows,p.groups={},{}
    for i=1,7 do
        local b=U.button(p,24,147+(i-1)*52,471,46,"",function(self) B.selected=self.item draw() end)
        b.title=U.label(b,14,0,326,46,"","entry")
        b.tag=U.label(b,343,0,113,46,"","lead",amber,"RIGHT")
        p.rows[i]=b
    end
    for i,title in ipairs(groups) do
        local b=U.box(p,nil,nil,541,45)
        W.move(b,p,531,196+(i-1)*52)
        U.rect(b,0,0,541,45,{.035,.067,.097})
        U.label(b,15,0,361,45,T(title),"copy",muted)
        b.value=U.label(b,384,0,137,45,"","subhead",nil,"RIGHT")
        p.groups[i]=b
    end
    p.prev=U.button(p,24,526,148,46,T("Previous"),function() page(B.page-1) end)
    p.page=U.label(p,183,526,123,46,"","copy",muted,"CENTER")
    p.next=U.button(p,338,526,157,46,T("Next"),function() page(B.page+1) end)
    p.review=U.button(p,795,526,277,46,T("Field review"),function()
        if not F.legacy.read(nil,true,B.selected) then return preview() end
        W.open(W.hub,F.transfer,B.selected)
    end)
    p.note=U.label(p,24,593,1048,64,"","copy",muted)
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    load()
end
function B.release()
    B.list,B.selected=nil,nil p.selected:SetText("") p.design:SetText("")
    for _,b in ipairs(p.rows) do b.item=nil b.title:SetText("") end
end

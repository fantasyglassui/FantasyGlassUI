local F=_G.FantasyGlassUI17
if not F then return end
local W,U,S,T=F.workspace,F.ui,F.settings,F.T
local B={}
F.components=B
local p,draw
local muted={.72,.82,.91}
local keys={"controlSkin","selectionMark","controlSize","panelShade","headerArt"}
local recipes={
    {"Original","Family","Edge",14,"Family",true},
    {"Inlaid","Outline","Corners",15,"Deep",true},
    {"Clear","Flat","Double",17,"Solid",false}
}
local function choose(i)
    for k,key in ipairs(keys) do S.edit(B.work,key,recipes[i][k+1]) end
    draw()
end
local function restore()
    B.work=F.copy(W.hub.draft)
    draw()
end
local function review()
    for _,key in ipairs(keys) do S.edit(W.hub.draft,key,B.work.values[key]) end
    W.back("Review")
end
draw=function()
    local v=B.work.values
    local s=F.style.forView(S.effective(v))
    F.art.panel(p,s)
    local count=0
    for i,key in ipairs(keys) do
        local b=p.fields[i]
        local changed=v[key]~=W.hub.draft.values[key]
        b:highlight(changed)
        b.value:SetText(S.display(key,v[key]))
        if changed then count=count+1 end
    end
    for i,b in ipairs(p.recipes) do
        local same=true
        for j,key in ipairs(keys) do if v[key]~=recipes[i][j+1] then same=false break end end
        b:highlight(same)
    end
    p.status:SetText(v.design.."   /   "..count.." changes")
    for i,b in ipairs(p.samples) do b:highlight(i==B.sample) end
    U.paint(p.track,s.accent)
    U.paint(p.tag,s.selection)
    local sample=({"Glass","Fantasy","Celestial"})[B.sample]
    p.name:SetText(sample.."    /    "..T("Preview"))
    p.note:SetText(s.clean and "Comfort or quality settings limit decoration." or "Select a tab to test the active mark.")
end
local function build()
    p=U.panel(1040,616)
    B.panel=p
    F.art.heading(p,411,T("Components"),"marquee")
    p.status=U.label(p,447,16,411,44,"","copy",muted,"RIGHT")
    p.back=U.button(p,878,16,138,44,T("Back"),function() W.back("Studio") end)
    p.fields,p.recipes,p.samples={},{},{}
    U.label(p,24,81,370,44,T("Interface Studio"),"banner")
    for i,key in ipairs(keys) do
        local b=U.button(p,24,136+(i-1)*69,426,60,"",function(self) S.next(B.work,self.key) draw() end)
        b.key=key
        U.label(b,17,0,242,60,T(S.fields[key].label),"copy")
        b.value=U.label(b,265,0,144,60,"","copy",muted,"RIGHT")
        p.fields[i]=b
    end
    U.label(p,480,81,450,44,T("Presets"),"banner")
    for i,r in ipairs(recipes) do
        local n=i
        p.recipes[i]=U.button(p,480+(i-1)*181,136,173,60,T(r[1]),function() choose(n) end)
    end
    U.rect(p,480,218,535,254,{.012,.021,.038})
    p.name=U.label(p,501,225,484,46,"","headline")
    for i,name in ipairs({"Glass","Fantasy","Celestial"}) do
        local n=i
        p.samples[i]=U.button(p,501+(i-1)*166,285,159,48,T(name),function() B.sample=n draw() end)
    end
    p.tag=U.rect(p,501,353,490,11,{0,0,0},"BORDER")
    p.track=U.rect(p,501,353,343,11,{1,1,1},"ARTWORK")
    U.label(p,501,371,489,39,T("Sample data").."    /    70%","copy")
    p.note=U.label(p,501,402,485,58,"","lead",muted)
    p.reset=U.button(p,24,501,201,48,T("Reset preview"),restore)
    p.review=U.previewButton(p,235,501,215,48,T("Review"),review)
    U.label(p,482,490,531,71,"Preview only. Review sends these five settings to your open draft. Back discards this preview.","lead",muted)
    U.label(p,24,560,990,41,"Save applied controls with /fgui components save NAME. Load them from Search or /fgui components load NAME.","lead",muted)
end
function B.open(hub)
    if not p then build() end
    B.sample=1
    restore()
end
function B.release() B.work=nil end

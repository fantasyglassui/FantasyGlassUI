local F=_G.FantasyGlassUI17
if not F then return end
local U,L,S,T=F.ui,F.layout,F.settings,F.T
local Scene={step=1}
F.rehearsal=Scene
-- All timestamps are frozen scenario coordinates. No live unit tokens or action slots are used.
local script={
    {"Approach","Rift Bolt",2.4,"Open","Available","The shield is a separate white segment. The cast and action have separate states."},
    {"Two warnings","Rift Bolt",.8,"Open","Cooling down","Tess drops to 41%. Rowan gains Magic. The cast permits interruption but this action is unavailable."},
    {"One ally","Rift Bolt",.4,"Open","Unknown","Tess has both conditions. The ability state is unknown. No instruction to use it is implied."},
    {"New cast","Rift Bolt",2.3,"Locked","Available","A new cast replaces the old one. The prior result has expired. Only Magic remains on Tess."},
    {"Roster change","Channel",1.2,"?","Unavailable","Kestrel takes Tess’s place. Both warnings withdraw. This channel counts down."},
    {"Leave party","No target",nil,"","Unavailable","No group or target remains. The personal frame stays in place."},
}
local function draw()
    local p=Scene.panel
    local d=Scene.copy
    local v=S.effective(d.values)
    local s=F.style.forView(v)
    local i=Scene.step
    local state=script[i]
    p.head:SetText("ROSTER REHEARSAL     /     "..s.family.."    ·    "..v.design)
    p.head:SetTextColor(unpack(s.accent))
    p.title:SetText(string.format("%02d    /    %02d       %s",i,#script,state[1]))
    F.art.panel(p,s)
    p.copy:SetText(state[6])
    U.font(p.copy,math.min(19,s.size+1))
    local units={"Mira","Warden",i==5 and "Kestrel" or "Tess","Rowan","Lark","Briar"}
    for n,card in ipairs(p.cards) do
        local party=n>2
        F.units.format(card,v,394,party and 66 or 100,n==2,party,party)
        if i==6 and n>1 then card:Hide()
        else
            local hp=({.78,.09,.90,.84,.82,.74})[n]
            if n==3 and (i==2 or i==3) then hp=.41 end
            F.units.draw(card,{name=units[n],hp=hp,power=.65,shield=n==1 and .18 or nil,
                class=n==1 and "MAGE" or "WARRIOR",incoming=n==3 and .16 or nil,value=hp*10000,maximum=10000,
                effect=((n==4 and i==2) or (n==3 and (i==3 or i==4))) and "Magic" or nil,threshold=45})
        end
    end
    if state[3] then
        p.target:SetText(string.format("%s     %.1f s     /     %s",state[2],state[3],state[4]))
        p.timeline:SetWidth(math.max(1,394*(i==5 and state[3]/2.4 or 1-state[3]/2.4)))
        U.paint(p.timeline,s.accent)
        p.timeline:Show()
    else p.target:SetText(state[2]) p.timeline:Hide() end
    p.action:SetText("Interrupt    /    "..state[5])
    U.font(p.target,math.min(20,s.size))
    U.font(p.action,math.min(20,s.size))
    p.empty:SetText(i==6 and "Party dismissed" or "")
    p.counter:SetText("Sample only   ·   Low 45%   ·   Magic   ·   "..v.font.."%")
    p.use.caption:SetText("Preview "..v.design)
end
local function finish(accept)
    local h=F.providers.providers.Options
    local design=Scene.copy.values.design
    Scene.close()
    if accept then S.edit(h.draft,"design",design) end
    h.open(accept and "Review" or "Studio")
end
local function build()
    local p=U.panel(920,662)
    Scene.panel=p
    local pale={.69,.84,.99}
    p.head=U.label(p,28,14,770,43,"","section")
    U.button(p,790,16,102,42,T("Back"),function() finish(false) end)
    p.counter=U.label(p,28,54,838,30,"","label",pale)
    p.cards={}
    for n=1,6 do
        local card=F.units.card(p)
        L.place(card,p,n==2 and 498 or 28,n<=2 and 96 or 264+(n-3)*72)
        p.cards[n]=card
    end
    p.empty=U.label(p,28,320,394,88,"","banner",pale,"CENTER")
    p.action=U.label(p,28,198,394,42,"","subhead")
    p.target=U.label(p,498,198,394,42,"","subhead")
    p.timeline=U.rect(p,498,241,394,4,pale,"ARTWORK")
    U.rect(p,498,264,394,280,{.017,.034,.055},"BORDER")
    p.title=U.label(p,520,278,350,54,"","subhead",pale)
    p.copy=U.label(p,520,330,350,128,"","entry")
    U.button(p,520,476,162,46,T("Previous"),function() Scene.step=(Scene.step-2)%#script+1 draw() end)
    U.button(p,692,476,178,46,T("Next"),function() Scene.step=Scene.step%#script+1 draw() end)
    p.design=U.button(p,28,578,180,54,"Next design",function() S.next(Scene.copy,"design") draw() end)
    p.still=U.button(p,218,578,204,54,"Toggle contrast",function()
        Scene.copy.values.contrast=not Scene.copy.values.contrast
        draw()
    end)
    p.textsize=U.button(p,434,578,190,54,"Text size",function() S.next(Scene.copy,"font") draw() end)
    p.use=U.button(p,636,578,256,54,"",function() finish(true) end)
end
function Scene.open(hub)
    if F.client.locked() or hub.moving then return end
    if not Scene.panel then build() end
    Scene.step,Scene.copy=1,F.copy(hub.draft)
    Scene.active=true
    hub.panel:Hide()
    U.unfocus(Scene.panel)
    F.menu.attach(hub,Scene.panel)
    U.fit(Scene.panel)
    draw()
    Scene.panel:Show()
end
function Scene.close()
    Scene.active=false
    Scene.copy=nil
    if Scene.panel then Scene.panel:Hide() end
end

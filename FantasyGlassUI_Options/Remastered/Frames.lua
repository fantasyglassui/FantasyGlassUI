local F=_G.FantasyGlassUI17
if not F then return end
local U,W,S,L,T=F.ui,F.workspace,F.settings,F.layout,F.T
local B={}
F.frameDesigner=B
local tabs={"Frames","Portrait","Party","Raid","Linked","Opponents"}
local controls={
    Frames={"hud","portraitStyle","portraits","finish","displayHP","growth","barHeight","frameWidth","frameHeight","pairGap"},
    Portrait={"portraits","portraitStyle","portraitShape","portraitSize","portraitCrop","targetCrop","portraitSpace","partyFaces","finish","design"},
    Party={"party","partySelf","partyPets","rangeFade","partyOrder","groupSize","groupDetail","roles","low","debuff"},
    Raid={"raid","raidColumns","raidOrder","raidCues","groupSize","groupDetail","roles","debuff","forecast","rangeFade"},
    Linked={"links","linkedCasts","cast","playerCast","auraView","resources","buttons","actionSource","cooldowns","actionDetails"},
    -- (17.0 in Fantasy Glass UI: boss and arena frames) their switches, their casts, and what their rows show; arena
    -- details in the place of the visual design, which the Portrait tab and the studio also hold
    Opponents={"bossFrames","arenaFrames","arenaDetails","opponentCasts","castFlow","castTime","castSurface","castWeight","displayHP","finish"}}
local scenes={
    Frames={"Rift Bolt","Incoming heal","Lost target","No readings"},
    Portrait={"Lead pair","Incoming heal","Lost target","No readings"},
    Party={"Five players","Both on Tess","New arrival","No readings"},
    Raid={"20 players","40 players","10 players","Roster change"},
    Linked={"Focus","Pet","Target of target","Opponents","All"},
    Opponents={"Boss fight","Arena","Both"}}
local people={"Tess","Rowan","Linden","Nessa","Mira","Bran","Sel","Estel","Niles","Orrin"}
local classes={"PRIEST","HUNTER","WARRIOR","ROGUE","MAGE"}
local role={"HEALER","DAMAGER","TANK","DAMAGER","DAMAGER"}
local p,draw
local Pv=F.preview       -- (17.0 in Fantasy Glass UI: previews show you) you, your group and your target in the samples
local function card(i,x,y,w,h,v,kind,m,flip)
    local c=p.cards[i] or F.units.card(p.scene)
    p.cards[i]=c
    W.move(c,p.scene,x,y)
    local small=kind~="Lead"
    local group=kind=="Party" or kind=="Raid"
    F.units.format(c,v,w,h,flip,small,kind=="Party" or kind=="Raid" and v.raidCues,group and kind or nil)
    m.threshold=v.low
    if m.hp then m.maximum=10000 m.value=math.floor(m.hp*m.maximum+.5) end
    c.previewMira=not m.real and m.name=="Mira"          -- (a real name may be secret: never compared)
    Pv.draw(c,m)
    if c.detail and c.detail:IsShown() then c.detail:SetText(m.status or "") end
    if c.petRow and c.petRow:IsShown() then c.petRow:SetText(m.pet or "") end
    -- (17.0 in Fantasy Glass UI: range fade) the sample member who is too far away, faded as rangeFade would
    c.rangeAlpha=nil
    c:SetAlpha(m.far and group and v.rangeFade~="Off" and not m.state and F.group.fadeAlpha(v) or 1)
    -- (17.0 in Fantasy Glass UI: designer cues) the dispel border and aggro edge on a sample member, with the live
    -- cue's own parts (Group.lua); a card reused from another tab keeps no boss icons or arena strip
    if c.auras then c.auras:Hide() end
    if c.pvp then c.pvp:Hide() end
    if group then F.group.cueSample(c,v,m.dispel,m.threat) else F.group.clearCue(c) end
    return c
end
-- The debuff type a sample member carries for the dispel border: the Party effect chosen, or Magic.
local dispelKinds={Magic=true,Curse=true,Poison=true,Disease=true,Bleed=true}
local function sampleDispel(v) return dispelKinds[v.debuff] and v.debuff or "Magic" end
-- The interrupt mark on a sample cast line (p.cast is a caption, so the mark stands on its own frame over it).
local function castMark(v,x,y,w,h)
    W.move(p.castMark,p.scene,x,y)
    p.castMark:SetSize(w,h)
    p.castMark:Show()
    F.encounter.kickSample(p.castMark,v)
end
-- (end designer cues)
local function pair(v)
    local w,h=L.dimensions(v)
    local gap=v.pairGap>0 and v.pairGap or (L.forms[v.layout] or L.forms.Centred).gap
    local stack=L.forms[v.layout].stack
    local scene=B.index
    local a=Pv.self({name="Mira",hp=.78,power=.64,class="MAGE"},v)
    local b=Pv.target({name="Warden",hp=.09,power=.29,class="WARRIOR"},v)
    if scene==2 then
        a.hp,a.incoming,a.shield=.41,v.forecast and .26 or nil,v.shields and .18 or nil
        b.hp=.62
    elseif scene==4 then
        a.hp,a.power,b.hp,b.power=nil,nil,nil,nil
    end
    card(1,0,0,w,h,v,"Lead",a)
    if scene~=3 then card(2,stack and 0 or w+gap,stack and h+10 or 0,w,h,v,"Lead",b,true) end
    local full=stack and w or 2*w+gap
    local height=stack and h*2+10 or h
    if B.tab=="Frames" and scene==1 and v.cast then
        W.move(p.bar,p.scene,full-w,height+4)
        p.bar:SetWidth(w)
        p.bar.base:SetWidth(w)
        p.bar.progress:SetWidth(w*.6)
        p.bar.caption:SetWidth(w-18)
        p.bar:Show()
        F.encounter.kickSample(p.bar,v)                  -- (17.0 in Fantasy Glass UI: designer cues)
        height=height+38
    end
    local note
    if B.tab=="Portrait" then
        local shown=v.portraits and p.cards[1].shownSource or "Hidden"
        note="Requested "..v.portraitStyle.."   /   Preview "..shown.."   /   "..v.portraitSize.." units."
    end
    return full,height,
        note or scene==3 and "Target withdrawn. The player stays in position." or
        scene==4 and "No health or power report. Empty readings stay unknown." or
        scene==2 and "Incoming healing and shields have separate bands when enabled." or
        a.real and T("You and your target, as the game names them. Health and power are samples.") or
        "Mira at 78%   /   Warden at 9%. Switch to Party for the same moment."
end
local function party(v)
    local base,line=L.groupMetrics(v)
    local width=L.dimensions(v)
    local height=base+(v.groupDetail and line or 0)+(v.partyPets and line or 0)
    -- (previews show you) yourself (sample 5) when Player in party is on, your members, then samples 1-4 to fill
    local list={}
    for n=1,4 do list[n]={slot=n,name=people[n],class=classes[n],role=role[n],hp=({.41,.89,.95,.73})[n],power=.35+n*.1} end
    local models=Pv.party(list,v,v.partySelf,{slot=5,name=people[5],class=classes[5],role=role[5],hp=.78,power=.85})
    local order,roles={},{}
    for i,m in ipairs(models) do order[i]=i roles[i]=m.role end
    F.group.order(order,v.partyOrder,roles)
    for i,k in ipairs(order) do
        local m=models[k]
        local n=m.slot
        if n==1 then m.status="Focus  /  Ready" elseif n==3 then m.status="Aggro" else m.status="Ready" end
        if n==2 then m.pet="Pet   63%   Lynx" end
        if n==4 and v.rangeFade~="Off" then m.far,m.status=true,"Far" end   -- (17.0 in Fantasy Glass UI: range fade)
        if n==(B.index==2 and 1 or 2) and v.debuff~="Off" then m.effect=v.debuff end
        if n==(B.index==2 and 1 or 2) then m.dispel=sampleDispel(v) end   -- (17.0 in Fantasy Glass UI: designer cues)
        if n==3 then m.threat=3 elseif n==1 then m.threat=1 end
        if B.index==3 and n==1 then
            m.hp,m.status=.95,"Waiting"
            if not m.real then m.name,m.class="Ari","MONK" end
        end
        if B.index==4 then m.hp,m.power,m.status,m.effect,m.pet=nil,nil,nil,nil,nil end
        card(i,0,(i-1)*(height+8),width,base,v,"Party",m)
    end
    return width,#order*(height+8)-8,
        "Low follows the selected threshold. Choose a Party effect to see a matching type. A match does not prove dispel availability."
end
local function raid(v)
    local n=({20,40,10,19})[B.index]
    local r=L.roster(v,3200,2400,n)
    -- (previews show you) the real roster in the first cells, samples after it
    local models=Pv.raid(function(j)
        return {name=people[(j-1)%10+1].." "..j,hp=(j*17%70+30)/100,power=.55,role=role[1+(j-1)%5]}
    end,n,v)
    local order,roles={},{}
    for i=1,n do order[i]=i roles[i]=models[i].role end
    F.group.order(order,v.raidOrder,roles)
    if v.raidOrder=="Group" or v.raidOrder=="Bands" then
        table.sort(order,function(a,b)
            local count=math.ceil(n/5)
            local ga,gb=(a-1)%count,(b-1)%count
            return ga<gb or ga==gb and a<b
        end)
    end
    local base=L.groupMetrics(v)
    local cols,first,last=r.columns,1,n
    if B.zoom then
        cols=math.max(1,math.min(r.columns,math.floor(624/(r.width+6))))
        local per=cols*math.max(1,math.floor(352/(r.height+6)))
        B.pages=math.ceil(n/per)
        B.page=math.min(B.page,B.pages)
        first=(B.page-1)*per+1
        last=math.min(n,first+per-1)
        p.next.caption:SetText(B.page.." / "..B.pages.."   ›")
    end
    for i=first,last do
        local j=order[i]
        local m=models[j]
        if j==1 then m.hp=.41 m.status="Target" end
        if j%6==2 and v.debuff~="Off" then m.effect=v.debuff end
        if j%6==2 then m.dispel=sampleDispel(v) end      -- (17.0 in Fantasy Glass UI: designer cues)
        if j%9==3 then m.threat=3 elseif j%9==6 then m.threat=1 end
        if j==7 then m.status,m.far="Far",true end   -- (17.0 in Fantasy Glass UI: range fade: faded when rangeFade is on)
        if B.index==4 and j==1 then m.hp,m.status=.87,"New" if not m.real then m.name="Ari" end end
        if j==11 then m.state="Offline" end
        local x,y=(i-first)%cols*(r.width+6),math.floor((i-first)/cols)*(r.height+6)
        if r.bands and not B.zoom then
            local count=math.ceil(n/5)
            x,y=r.gutter+math.floor((j-1)/count)*(r.width+6),((j-1)%count)*(r.height+10)
        end
        card(i,x,y,r.width,base,v,"Raid",m)
    end
    if B.zoom then
        return cols*(r.width+6)-6,math.ceil((last-first+1)/cols)*(r.height+6)-6,
            "Positions "..first.." to "..last.." of "..n.." in display order. The detail view wraps cells to preserve their size."
    end
    return r.w,r.h,"Choose 1:1 to inspect individual cells. Layout Library checks the footprint at your screen size."
end
local function linked(v)
    local names={{"Focus   /   Warden"},{"Pet   /   Lynx"},{"ToT   /   Tess"},
        {"Arena 1   /   Sel","Arena 2   /   Orrin","Arena 3   /   Nessa","Arena 4   /   Bran","Arena 5   /   Ari"},
        {"Focus   /   Warden","Pet   /   Lynx","ToT   /   Tess"}}
    local list=names[B.index]
    local base,line=L.groupMetrics(v)
    local h=base+(v.linkedCasts and line or 0)
    local w=L.dimensions(v)
    local width=v.buttons and math.max(w,524) or w
    local x=(width-w)/2
    for i,name in ipairs(list) do
        local y=(i-1)*(h+8)
        card(i,x,y,w,base,v,"Linked",{name=name,hp=.79-i*.09,power=.38})
        if v.linkedCasts and (B.index==1 or B.index==4 or B.index==5) and i==1 then
            W.move(p.cast,p.scene,x+4,y+base)
            p.cast:SetSize(w-8,line)
            p.cast:Show()
            castMark(v,x+4,y+base,w-8,line)              -- (17.0 in Fantasy Glass UI: designer cues)
        end
    end
    local height=#list*(h+8)-8
    if v.buttons then
        local s=F.style.forView(v)
        local sample={"Far","2/3","PWR","x100","?","Near"}
        local icons={"gem_star","gem_diamond","gem_hex","gem_snow","gem_tear","gem_flame"}
        for i=1,12 do
            local slot=p.slots[i]
            if not slot then
                slot=U.box(p.scene,nil,nil,40,60)
                U.rect(slot,0,0,40,40,{.065,.10,.16})
                slot.number=U.label(slot,0,24,40,16,"",12,nil,"CENTER")
                slot.status=U.label(slot,0,0,40,26,"",16,{1,.85,.46},"CENTER")
                slot.extra=U.label(slot,0,40,40,20,"",12,nil,"CENTER")
                p.slots[i]=slot
            end
            W.move(slot,p.scene,(width-524)/2+(i-1)*44,height+15)
            local id=(i-1)%6+1
            local cooling=v.cooldowns and i==5
            F.art.layer(slot,"icon",not cooling and F.style.root..icons[id],8,0,24,24,.88,"BORDER")
            if slot.icon then slot.icon:SetVertexColor(unpack(s.light)) end
            slot.status:SetText(cooling and "6" or "")
            slot.extra:SetText(v.actionDetails and sample[id] or "")
            slot.number:SetText((v.actionSource=="Fixed" and "S" or "B")..i)
            slot:Show()
        end
        height=height+(v.actionDetails and 75 or 55)
        return width,height,"Sample slots only. Far means out of range. PWR means insufficient power. A countdown ending cannot confirm availability."
    end
    return width,height,"Sample links are independent of live visibility. Set Linked units to choose which subjects the HUD follows."
end
-- (17.0 in Fantasy Glass UI: boss and arena frames) the boss and arena columns as they stand on the right side, with
-- a cast line under the first row of each when opponentCasts is on. Sample data only.
local function opponents(v)
    local O=F.opponents
    local w,base,step,_,_,line=O.geometry(v)
    local sets={}
    -- (previews show you) labelled samples, or the real boss or arena enemy while such a fight is on
    if B.index~=2 and v.bossFrames then sets[#sets+1]={kind="boss",rows=Pv.opponents("boss",{"Onyxia","Whelp","Whelp"},v)} end
    if B.index~=1 and v.arenaFrames then sets[#sets+1]={kind="arena",rows=Pv.opponents("arena",{"Sel","Orrin","Nessa"},v)} end
    local cols=#sets
    local right=(cols>1 and 2*w+12 or w)
    local n,live=0,false
    for c,set in ipairs(sets) do
        local x=cols>1 and set.kind=="arena" and 0 or right-w
        for i,row in ipairs(set.rows) do
            n=n+1
            live=live or row.real==true
            local y=(i-1)*step
            local f=card(n,x,y,w,base,v,"Linked",{name=row.name,real=row.real,hp=.9-i*.17,power=.5})
            if line>0 and i==1 and c==1 then
                W.move(p.cast,p.scene,x+4,y+base)
                p.cast:SetSize(w-8,line)
                p.cast:Show()
                castMark(v,x+4,y+base,w-8,line)          -- (17.0 in Fantasy Glass UI: designer cues)
            end
            -- (17.0 in Fantasy Glass UI: designer cues) boss debuff icons under the row, the arena strip beside it
            if set.kind=="arena" then O.detailsSample(f,v) end
            if F.bossAuras then F.bossAuras.sample(f,set.kind,v,w,base+line) end
        end
    end
    if n==0 then return w,base,"Boss frames and Arena frames are both off. The game's own frames show instead." end
    if live then return math.max(w,right),3*step-8,T("Names from this fight. Health and power are samples.") end
    return math.max(w,right),3*step-8,"Sample rows only. The frames stand down the right side; with both sets on, the arena column stands one column in."
end
local samples={Frames=pair,Portrait=pair,Party=party,Raid=raid,Linked=linked,Opponents=opponents}
draw=function()
    local d=B.saved and F.saved or B.draft.values
    local v=S.effective(d)
    local style=F.style.forView(v)
    F.art.panel(p,style)
    for i,b in ipairs(p.tabs) do b:highlight(tabs[i]==B.tab) end
    for i,b in ipairs(p.controls) do
        local key=controls[B.tab][i]
        b.key=key
        b.field:SetText(T(S.fields[key].label))
        b.value:SetText(S.display(key,d[key]))
        b:highlight(d[key]~=W.hub.draft.values[key])
    end
    if B.tab=="Raid" then
        p.zoom:Show()
        p.zoom.caption:SetText(B.zoom and T("Overview") or "1:1")
    else p.zoom:Hide() end
    if B.tab=="Raid" and B.zoom then p.next:Show() p.title:SetWidth(281)
    else p.next:Hide() p.title:SetWidth(394) end
    p.cast:Hide()
    p.bar:Hide()
    p.castMark:Hide()                                    -- (17.0 in Fantasy Glass UI: designer cues)
    U.paint(p.bar.base,style.button)
    U.paint(p.bar.progress,style.accent)
    F.art.layer(p.viewport,"surface",not style.clean and style.path..style.surface,0,0,644,372,.12,"BACKGROUND")
    for _,slot in ipairs(p.slots) do slot:Hide() end
    for _,c in ipairs(p.cards) do c:Hide() end
    local w,h,description=samples[B.tab](v)
    local scale=math.min(1,618/w,346/h)
    p.scene:SetSize(w,h)
    p.scene:SetScale(scale)
    W.move(p.scene,p.viewport,(644/scale-w)/2,(372/scale-h)/2)
    p.case.caption:SetText(scenes[B.tab][B.index].."    ›")
    p.title:SetText(T("Sample data").."   /   "..v.design.."   /   "..math.floor(scale*100+.5).."%")
    if B.tab=="Portrait" then p.gallery:Show() p.note:SetWidth(409) else p.gallery:Hide() p.note:SetWidth(638) end
    p.note:SetText(description)
    p.saved.caption:SetText(B.saved and T("Show draft") or T("Show saved"))
    p.saved:highlight(B.saved)
    p.tip:SetText(B.sequence and (B.sequence.name.."   /   "..B.position.." of "..#B.sequence.items.."    ·    Advance with the scene button.") or B.saved and "Viewing applied settings. Editing resumes the draft." or
        "Left or right click to change a value. Samples have no game actions.")
end
local function build()
    p=U.panel(1136,688)
    B.panel=p
    F.art.heading(p,370,T("Unit Frame Designer"),23)
    p.tabs={}
    for i,name in ipairs(tabs) do
        local tab=name
        p.tabs[i]=U.button(p,385+(i-1)*122,16,116,44,T(name),function()   -- (six tabs since the boss and arena tab)
            B.sequence=nil
            B.tab,B.index,B.page,B.zoom=tab,1,1,false
            draw()
        end)
    end
    p.tip=U.label(p,24,76,412,61,"",15,{.8,.88,.96})
    p.controls={}
    for i=1,10 do
        local b=U.button(p,24+(i-1)%2*214,150+math.floor((i-1)/2)*83,204,74,"",function(self,button)
            B.saved=false
            S.next(B.draft,self.key,button=="RightButton" and -1 or 1)
            draw()
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.field=U.label(b,12,3,181,28,"",14,{.78,.86,.94})
        b.value=U.label(b,12,28,181,39,"",18)
        p.controls[i]=b
    end
    p.title=U.label(p,472,84,394,45,"",16)
    p.case=U.button(p,875,84,237,45,"",function()
        B.page=1
        if B.sequence then
            B.position=B.position%#B.sequence.items+1
            B.tab,B.index=F.framePresets.case(B.sequence.items[B.position])
            B.zoom=false
        else B.index=B.index%#scenes[B.tab]+1 end
        draw()
    end)
    p.viewport=U.box(p,468,150,644,372)
    U.rect(p.viewport,0,0,644,372,{.012,.021,.04})
    p.scene=U.box(p.viewport,nil,nil,1,1)
    p.cast=U.label(p.scene,0,0,300,20,"Rift Bolt    /    Open    /    0.8 s",14,{1,.84,.5})
    p.castMark=U.box(p.scene,nil,nil,300,20)            -- (17.0 in Fantasy Glass UI: designer cues) the mark's frame
    p.castMark:EnableMouse(false)
    p.bar=U.box(p.scene,nil,nil,320,34)
    p.bar.base=U.rect(p.bar,0,0,320,34,{0,0,0})
    p.bar.progress=U.rect(p.bar,0,31,160,3,{1,1,1},"ARTWORK")
    p.bar.caption=U.label(p.bar,9,0,302,31,"Rift Bolt    /    Open    /    0.8 s",15)
    p.cards,p.slots={},{}
    p.note=U.label(p,472,532,638,64,"",15,{.8,.88,.96})
    p.gallery=U.button(p,894,539,217,50,T("Portrait gallery"),function()
        W.hub.draft.values=B.draft.values
        W.open(W.hub,F.bezels)
    end)
    p.cancel=U.button(p,24,612,121,48,T("Cancel"),function() W.back("Studio") end)
    p.reset=U.button(p,153,612,141,48,T("Reset preview"),function()
        B.draft,B.saved=F.copy(W.hub.draft),false
        draw()
    end)
    p.saved=U.button(p,302,612,141,48,T("Show saved"),function() B.saved=not B.saved draw() end)
    p.zoom=U.button(p,451,612,73,48,"1:1",function()
        B.zoom,B.page=not B.zoom,1
        draw()
    end)
    p.next=U.button(p,758,84,108,45,"",function()
        B.page=B.page%B.pages+1
        draw()
    end)
    p.auras=U.button(p,532,612,113,48,T("Auras"),function()
        W.hub.draft.values=B.draft.values
        W.open(W.hub,F.auraStudio)
    end)
    p.formation=U.button(p,653,612,126,48,T("Formation"),function()
        W.hub.draft.values=B.draft.values
        W.open(W.hub,F.formation)
    end)
    p.trial=U.button(p,789,612,111,48,T("Client trial"),function()
        W.hub.draft.values=B.draft.values
        W.open(W.hub,F.trialView)
    end)
    p.review=U.previewButton(p,910,612,202,48,T("Review"),function()
        W.hub.draft.values=B.draft.values
        W.back("Review")
    end)
end
function B.open(hub,tab)
    if not p then build() end
    B.tab,B.index,B.saved=controls[tab] and tab or "Frames",1,false
    B.page,B.zoom=1,false
    if type(tab)=="table" then
        B.sequence,B.position=tab,1
        B.tab,B.index=F.framePresets.case(tab.items[1])
    end
    B.draft=F.copy(hub.draft)
    draw()
end
function B.release() B.draft,B.tab,B.index,B.saved,B.sequence,B.position=nil,nil,nil,nil,nil,nil end

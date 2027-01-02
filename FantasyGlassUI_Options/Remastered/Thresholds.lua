local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.thresholds=B
local p,draw
local M=F.readouts
local kinds={{"Combo",5},{"Holy",5},{"Arcane",4},{"Chi",6},{"Essence",6},{"Shards",5}}
local function stage()
    for _,t in ipairs(kinds) do local key="goal"..t[1] S.edit(W.hub.draft,key,B.work.values[key]) end
    for _,k in ipairs({"pointShape","pointRule","pointReverse","resources"}) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
draw=function()
    local v=B.work.values
    local out=0
    for i,t in ipairs(kinds) do
        local r=p.rows[i]
        local goal=v["goal"..t[1]]
        local demo={name=t[1],max=t[2],value=(i+B.step)%(t[2]+1)}
        local _,met=M.threshold(demo,v)
        M.drawPoints(r.strip,demo,B.style,v)
        r.goal.caption:SetText(goal==0 and T("Off") or tostring(goal))
        local status=goal==0 and "Default" or goal>t[2] and "Out of range" or met and "Reached" or "Waiting"
        if goal>t[2] then out=out+1 end
        r.state:SetText(T(status))
        r.goal:highlight(not not met)
    end
    p.thresholdRule.caption:SetText(T(v.pointRule))
    p.enabled.caption:SetText(T("Class resources").."   /   "..S.display("resources",v.resources))
    p.shape.caption:SetText(T(v.pointShape))
    p.reverse:highlight(v.pointReverse)
    p.note:SetText(out>0 and "One or more goals exceed the sample maximum. The regular cue applies until the goal fits the actual maximum." or
        "A small marker identifies the chosen point. An exclamation mark signals a match. Off uses the regular resource cue. The HUD is a separate setting.")
end
local function change(self,mouse)
    S.next(B.work,self.key,mouse=="RightButton" and -1 or self.delta) draw()
end
local function build()
    p=U.panel(1136,690) B.panel=p
    F.art.heading(p,378,T("Resource thresholds"),"masthead")
    p.thresholdRule=U.button(p,401,16,162,44,"",change) p.thresholdRule.key="pointRule"
    p.shape=U.button(p,573,16,154,44,"",change) p.shape.key="pointShape"
    p.reverse=U.button(p,737,16,144,44,T("Reverse fill"),change) p.reverse.key="pointReverse"
    p.enabled=U.button(p,891,16,221,44,"",change) p.enabled.key="resources"
    U.label(p,30,81,149,44,T("Resource"),"copy",muted)
    U.label(p,160,81,213,44,T("Threshold"),"copy",muted,"CENTER")
    U.label(p,406,81,493,44,T("Sample"),"entry",muted)
    U.label(p,928,81,170,44,T("Status"),"copy",muted,"RIGHT")
    p.rows={}
    for i,t in ipairs(kinds) do
        local y=133+(i-1)*69
        local r={}
        U.rect(p,24,y,1088,60,{.013,.029,.051},"BORDER")
        U.label(p,36,y,116,60,T(t[1]),"entry")
        r.less=U.button(p,161,y+7,46,46,"-",change) r.less.delta=-1
        r.goal=U.button(p,214,y+7,98,46,"",change) r.goal:RegisterForClicks("LeftButtonUp","RightButtonUp")
        r.plus=U.button(p,319,y+7,46,46,"+",change)
        r.less.key,r.goal.key,r.plus.key="goal"..t[1],"goal"..t[1],"goal"..t[1]
        r.strip=M.pointStrip(p,536,46) W.move(r.strip,p,397,y+7)
        r.state=U.label(p,937,y,159,60,"","lead",amber,"RIGHT")
        p.rows[i]=r
    end
    p.note=U.label(p,24,546,1088,56,"","copy",muted)
    p.cancel=U.button(p,24,617,138,48,T("Cancel"),function() W.back("Layout") end)
    p.advance=U.button(p,174,617,180,48,T("Next sample"),function() B.step=(B.step+1)%210 draw() end)
    p.reset=U.button(p,366,617,166,48,T("Reset"),function() B.work=F.copy(W.hub.draft) draw() end)
    p.history=U.button(p,544,617,210,48,T("Resource history"),function() stage() W.open(W.hub,F.pulse) end)
    p.studio=U.button(p,766,617,200,48,T("Resource studio"),function() stage() W.open(W.hub,F.resourceView) end)
    p.review=U.previewButton(p,977,617,135,48,T("Review"),function() stage() W.back("Review") end)
end
function B.open(hub)
    if not p then build() end
    B.work,B.step=F.copy(hub.draft),3 B.style=F.style.forView(S.effective(B.work.values))
    F.art.panel(p,B.style) draw()
end
function B.release() B.work,B.style=nil,nil end

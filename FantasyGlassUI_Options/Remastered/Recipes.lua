local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.recipeView=B
local p,owner,draw,refresh
local function clear(note)
    B.rows,B.source=nil,nil
    for _,list in ipairs({p.steps,p.inputs}) do
        for _,b in ipairs(list) do b:Hide() b.key=nil b.caption:SetText("") end
    end
    for _,b in ipairs({p.next,p.more,p.basket,p.budget}) do b:Hide() end
    p.title:SetText("") p.value:SetText("") p.hint:SetText("")
    p.note:SetText(note or "Bags or projects changed. Refresh the recipe list.")
end
draw=function()
    if not B.rows then return end
    local start=math.floor((B.index-1)/6)*6
    for i,b in ipairs(p.steps) do
        local row=B.rows[start+i]
        if row then
            b.key=start+i
            b.caption:SetText(b.key.."    "..row.label)
            b:highlight(b.key==B.index) b:Show()
        else b:Hide() end
    end
    local r=B.rows[B.index]
    p.title:SetText(r.label..(r.output and "    /    #"..r.output or ""))
    p.value:SetText(T("Target").."   "..r.target.."      "..T("From bags").."   "..r.held.."      "..T("Batches").."   "..r.batches)
    p.hint:SetText(r.batches==0 and "Covered by bags. No materials needed." or
        T("Produced").."   "..r.produced.."      "..T("Surplus").."   "..r.surplus)
    for i,b in ipairs(p.inputs) do
        local a=r.inputs[B.offset+i]
        if a then
            b.key=a.id
            local label=F.index.title(a.id)
            b.title:SetText(type(label)=="string" and label or "#"..a.id)
            b.amount:SetText(a.per.."  ×  "..r.batches.."   =   "..a.need)
            b:Show()
        else b:Hide() end
    end
    if #B.rows>6 then p.next:Show() end
    if #r.inputs>5 then p.more:Show() else p.more:Hide() end
    if not B.scratch then p.basket:Show() p.budget:Show() end
    p.note:SetText(B.scratch and "Simulation ignores intermediate stock. Return to Use bags for live costs." or
        "Inputs are per batch. Components use bag stock first. Select an input to locate stacks.")
end
refresh=function()
    clear()
    p.stock.caption:SetText(T(B.scratch and "From scratch" or "Use bags"))
    local w,why=P.require("Workbench")
    if not w then return clear(why or "Workbench unavailable.") end
    local t=P.data("Workbench")
    if not t or not w.valid(t) then return clear("Invalid project data.") end
    local _,msg,_,rows=w.chain(t,B.scratch)
    if not rows then return clear(msg) end
    B.rows,B.index,B.offset,B.source=rows,1,0,t
    draw()
end
local function build()
    p=U.panel(1112,676) B.panel=p
    F.art.heading(p,400,T("Recipe steps"),"masthead")
    p.stock=U.button(p,452,16,182,44,"",function() B.scratch=not B.scratch refresh() end)
    p.allocation=U.button(p,645,16,157,44,T("Allocation"),function() W.open(W.hub,F.allocation) end)
    p.refresh=U.button(p,813,16,137,44,T("Refresh"),refresh)
    p.back=U.button(p,961,16,127,44,T("Back"),function() W.back("Field") end)
    U.label(p,24,86,387,46,T("Production order"),"banner")
    p.title=U.label(p,457,86,624,46,"","banner")
    p.value=U.label(p,457,139,624,41,"","subhead",muted)
    p.hint=U.label(p,457,180,624,41,"","subhead",amber)
    p.steps,p.inputs={},{}
    for i=1,6 do
        p.steps[i]=U.button(p,24,147+(i-1)*66,400,58,"",function(b)
            if b.key then B.index,B.offset=b.key,0 draw() end
        end)
    end
    for i=1,5 do
        local b=U.button(p,457,240+(i-1)*60,631,52,"",function(self)
            if not self.key or B.source~=P.data("Workbench") then return clear() end
            W.open(W.hub,F.stock,tostring(self.key))
        end)
        b.title=U.label(b,15,0,330,52,"","entry")
        b.amount=U.label(b,350,0,266,52,"","copy",muted,"RIGHT")
        p.inputs[i]=b
    end
    p.compare=U.button(p,184,554,240,45,T("Recipe comparison"),function() W.open(W.hub,F.alternatives) end)
    p.next=U.button(p,24,554,148,45,T("Next"),function() B.index,B.offset=B.index<=6 and 7 or 1,0 draw() end)
    p.more=U.button(p,457,554,118,45,T("More"),function() B.offset=B.offset+5 if B.offset>=#B.rows[B.index].inputs then B.offset=0 end draw() end)
    p.budget=U.button(p,648,554,210,45,T("Project budget"),function() W.open(W.hub,F.budgetBook,"chain") end)
    p.basket=U.button(p,872,554,216,45,T("Merchant basket"),function() W.open(W.hub,F.basket,"chain") end)
    p.note=U.label(p,24,610,1060,47,"","copy",muted)
end
owner=R.register("RecipeView",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"BAG_UPDATE","BAG_UPDATE_DELAYED","@projects","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,function() clear() end) end
end})
function B.open(hub,args)
    if not p then build() end
    B.scratch=args=="scratch"
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear("") end

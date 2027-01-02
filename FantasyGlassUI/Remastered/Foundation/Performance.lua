local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local R,S,C=F.runtime,F.settings,F.client
local A={step=0,windows=0,cool=0,events=0}
F.performance=A
local levels=S.fields.quality.choices
local ranks={}
for i,n in ipairs(levels) do ranks[n]=i end
local function clearWindow()
    A.bins,A.elapsed,A.n={},0,0
end
local function reset(reason)
    clearWindow()
    A.low,A.high,A.cool=0,0,0
    A.step,A.probe,A.blocked=0,nil,false
    A.last,A.reason=nil,reason
end
function A.limit(v)
    local active=not (F.safe or F.pauseRules or v.adaptive=="Off" or v.plain or F.quiet)
    local raid=v.adaptive=="Hybrid" and C.get(IsInRaid)==true
    if active and raid and ranks[v.quality]>3 then v.quality="Balanced" end
    local signature=table.concat({active and v.adaptive or "Off",v.quality,tostring(v.targetFPS),v.design,tostring(raid)},"/")
    if A.signature~=signature then
        A.signature=signature
        reset("Preferences changed")
        A.proposal=nil
        A.trial=nil
    end
    A.enabled=active and ranks[v.quality]>2
    A.ceiling=ranks[v.quality]
    if A.enabled then v.quality=levels[math.max(2,A.ceiling-A.step)] end
end
local function percentile()
    local rank=math.ceil(A.n*.95)
    local count=0
    for k=1,4000 do
        count=count+(A.bins[k] or 0)
        if count>=rank then return k/4 end
    end
end
local owner
local function apply(delta,reason)
    A.step=math.min(math.max(0,A.ceiling-2),math.max(0,A.step+delta))
    A.cool,A.low,A.high=15,0,0
    A.reason=reason
    -- Refresh eligible artwork. No profile revision or saved setting is changed.
    S.refresh()
end
local function finishTrial()
    local scores=A.trial
    A.trial=nil
    table.sort(scores)
    local median=scores[2]
    local current=ranks[F.saved.quality]
    local level=current
    if median>1250/F.saved.targetFPS and current>2 then level=current-1 end
    A.proposal={quality=levels[level],p95=median,revision=F.revision}
    A.reason="Calibration finished"
    F.say(string.format("Calibration · %.2f ms median window p95 · %s. /fgui calibrate review",median,levels[level]))
    R.reconcile()
end
local function window(value)
    A.last,A.windows=value,A.windows+1
    if A.trial then
        A.trial[#A.trial+1]=value
        if #A.trial==3 then finishTrial() end
        return
    end
    local target=1000/F.current.targetFPS
    A.high=value>target*1.25 and A.high+1 or 0
    A.low=value<=target*1.05 and A.low+1 or 0
    if A.cool>0 then return end
    if A.probe then
        local before=A.probe
        A.probe=nil
        if value>=before*.97 then
            A.blocked=true
            apply(-1,"No clear benefit. Further reductions paused.")
            return
        end
    end
    if A.high>=2 and A.step<A.ceiling-2 and not A.blocked then
        A.probe=value
        apply(1,"Sustained slow intervals")
    elseif A.low>=4 and A.step>0 then
        apply(-1,"Four stable windows")
    end
end
local function sample(_,dt)
    if not F.finite(dt) or dt<=0 or dt>1 or A.n>=4000 then
        clearWindow()
        A.high,A.low,A.probe=0,0,nil
        if A.trial then A.trial={} end
        A.reason="Sample interrupted"
        return
    end
    local bin=math.ceil(dt*4000)
    A.bins[bin]=(A.bins[bin] or 0)+1
    A.elapsed,A.n=A.elapsed+dt,A.n+1
    A.cool=math.max(0,A.cool-dt)
    if A.elapsed>=4.999999 then
        local p95=percentile()
        clearWindow()
        if p95 then window(p95) end
    end
end
local function boundary(event)
    if A.trial then
        A.trial=nil
        F.say("Calibration cancelled because the scene changed.")
    end
    local changed=A.step>0
    reset(event)
    if changed then S.refresh() else R.reconcile() end
end
owner=R.register("Performance",{
    wanted=function() return not F.safe and (A.enabled or A.trial~=nil) end,
    start=function(o)
        A.frame=A.frame or CreateFrame("Frame")
        clearWindow()
        A.frame:SetScript("OnUpdate",function(self,dt)
            if not F.try("Performance","sample",sample,self,dt) then
                R.stop(o,"Failed")
                A.enabled=false
                reset("Sampler unavailable")
                S.refresh()
            end
        end)
        for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","GROUP_ROSTER_UPDATE","DISPLAY_SIZE_CHANGED"}) do
            R.on(o,event,boundary)
        end
    end,
    stop=function()
        if A.frame then A.frame:SetScript("OnUpdate",nil) end
        A.trial=nil
        clearWindow()
    end})
function A.status()
    local measured=A.last and string.format("%.2f ms p95",A.last) or "No complete window"
    local active=A.trial and ("Calibration "..#A.trial.."/3") or owner.state
    return table.concat({active.."   ·   "..measured,"Target "..F.saved.targetFPS.." FPS",
        "Saved "..F.saved.quality.."   /   Effective "..F.current.quality,A.reason or ""},"\n")
end
function A.calibrate(arg)
    if arg=="status" then return A.status() end
    if arg=="cancel" then
        A.trial,A.proposal=nil,nil
        clearWindow()
        R.reconcile()
        return "Calibration cancelled."
    end
    if arg=="review" then
        if not A.proposal or F.revision~=A.proposal.revision then return "No current result. Run calibration again." end
        if A.proposal.quality==F.saved.quality then return "Keep "..F.saved.quality.." for this sample." end
        local d=S.begin()
        S.edit(d,"quality",A.proposal.quality)
        return F.providers.open("Review",d)
    end
    if arg~="" and arg~="start" then return "/fgui calibrate start, status, review or cancel" end
    if C.locked() or F.safe then return "Start calibration outside combat." end
    if A.step>0 or F.current.quality~=F.saved.quality then return "Pause rules and clear temporary quality limits before measuring." end
    reset("Manual calibration")
    A.proposal,A.trial=nil,{}
    if not R.start(owner) then A.trial=nil return "Sampler unavailable." end
    return "Stay in the same scene for three five-second windows. /fgui calibrate cancel to stop."
end

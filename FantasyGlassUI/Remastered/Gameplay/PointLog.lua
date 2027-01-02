local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- One fight, in memory, only on request. Coalesce bursty power events.
local R,C,M=F.runtime,F.client,F.readouts
local H={limit=60}
F.pointLog=H
function H.reset()
    H.rows,H.active,H.dropped,H.started,H.last={},false,0,nil,nil
end
H.reset()
function H.record(t,r)
    if not H.active then return end
    if not F.finite(t) or t<H.last then H.reset() return end
    H.last=t
    local rows=H.rows
    local a=rows[#rows]
    local name=r and r.name
    local value=r and r.value
    local cap=r and r.max
    local goal,hit
    if r then goal,hit=M.threshold(r,F.current) end
    local rule=goal and F.current.pointRule or nil
    if a and a.name==name and a.value==value and a.max==cap and a.rule==rule and a.goal==goal then return end
    if #rows==H.limit then table.remove(rows,1) H.dropped=H.dropped+1 end
    rows[#rows+1]={at=t-H.started,name=name,value=value,max=cap,goal=goal,hit=hit,rule=rule}
end
function H.summary(rows)
    local t={entered=0,gaps=0,up=0,down=0}
    for i,b in ipairs(rows) do
        local a=rows[i-1]
        if not b.name then t.gaps=t.gaps+1
        elseif a and a.name==b.name and a.max==b.max then
            local delta=b.value-a.value
            if delta>0 then t.up=t.up+delta else t.down=t.down-delta end
            if b.hit and a.hit==false and b.goal==a.goal and b.rule==a.rule then t.entered=t.entered+1 end
        end
    end
    return t
end
local function sample()
    if H.active then H.record(C.number(GetTime),M.observePoints()) end
end
R.register("PointHistory",{
    wanted=function() return F.current.pointLog end,
    start=function(o)
        local function clear()
            R.cancel(o) H.reset()
        end
        local function begin()
            if H.active then return end
            clear()
            local t=C.number(GetTime)
            if not t then return end
            H.active,H.started,H.last=true,t,t
            sample()
        end
        local function changed(_,unit)
            if not H.active then return end
            if C.hidden(unit) then
                R.cancel(o,"value")
                H.record(C.number(GetTime))
                return
            end
            if unit~="player" then return end
            if not R.schedule(o,"value",2,sample) then H.record(C.number(GetTime)) end
        end
        assert(R.on(o,"PLAYER_REGEN_DISABLED",begin))
        assert(R.on(o,"PLAYER_REGEN_ENABLED",function()
            R.cancel(o)
            if H.active then sample() H.active=false end
        end))
        R.on(o,"PLAYER_ENTERING_WORLD",clear)
        for _,ev in ipairs({"UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UPDATE_SHAPESHIFT_FORM","PLAYER_SPECIALIZATION_CHANGED"}) do
            if ev=="UPDATE_SHAPESHIFT_FORM" then R.on(o,ev,function() changed(nil,"player") end)
            else R.on(o,ev,changed) end
        end
    end,
    stop=H.reset,
})

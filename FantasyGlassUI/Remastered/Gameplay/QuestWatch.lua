local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C,R=F.client,F.runtime
local Q={}
F.questWatch=Q
local function field(t,key)
    if type(t)~="table" or C.hidden(t) then return nil end
    local ok,v=pcall(function() return t[key] end)
    if ok and not C.hidden(v) then return v end
    return nil
end
local function id(n) return F.finite(n) and n>0 and n<2147483648 and n==math.floor(n) end
local function quest(i)
    local t=C.get(C.method(C_QuestLog,"GetInfo"),i)
    local q=field(t,"questID")
    if not id(q) or field(t,"isHeader")==true then return end
    local label=field(t,"title") or C.get(C.method(C_QuestLog,"GetTitleForQuestID"),q)
    local complete=C.get(C.method(C_QuestLog,"IsComplete"),q)
    local state=complete==true and "Complete" or complete==false and "In progress" or "Unknown"
    return {slot=i,id=q,key=tostring(q),label=F.clean(label,256) and label or F.T("Quest").." "..q,
        source=F.T(state),state=state,quest=true}
end
Q.quest=quest
function Q.objectives(row)
    local current=quest(row.slot)
    if not current or current.id~=row.id or current.label~=row.label then return end
    local t=C.get(C.method(C_QuestLog,"GetQuestObjectives"),row.id)
    local result={}
    for i=1,16 do
        local item=field(t,i)
        if not item then break end
        local text=field(item,"text")
        if F.clean(text,240) then
            local entry={text=text}
            local done=field(item,"finished")
            if type(done)=="boolean" then entry.done=done end
            local n,max=field(item,"numFulfilled"),field(item,"numRequired")
            if id(max) and F.finite(n) and n>=0 and n<=max and n%1==0 then entry.n,entry.max=n,max end
            result[#result+1]=entry
        end
    end
    return result
end

-- A favorite is a quest ID only. Titles and progress belong to this snapshot.
function Q.start(owner,done,bookmarks)
    R.cancel(owner,"favoriteLog")
    local j,expected=F.journal.get()
    if not j then return done(nil,"Journal unavailable.") end
    local order=bookmarks or j.favorites or {}
    if #order==0 then return done({},"No favorites. Choose a quest in Objectives.") end
    local targets,found={},{}
    for _,n in ipairs(order) do targets[n]=true end
    local count=C.number(C.method(C_QuestLog,"GetNumQuestLogEntries"))
    if not count or count<0 or count%1~=0 or type(C.method(C_QuestLog,"GetInfo"))~="function" then return done(nil,"Quest log unavailable.") end
    local cursor,limit=1,math.min(count,400)
    local function batch()
        local now,token=F.journal.get()
        if not now or token~=expected or C.number(C.method(C_QuestLog,"GetNumQuestLogEntries"))~=count then return done(nil,"Log changed. Refresh.") end
        local last=math.min(limit,cursor+31)
        for i=cursor,last do
            local entry=quest(i)
            if entry and targets[entry.id] then found[entry.id]=entry end
        end
        cursor=last+1
        if last<limit then
            if not R.schedule(owner,"favoriteLog",2,batch) then done(nil,"Queue busy. Refresh.") end
            return
        end
        local rows={}
        for _,n in ipairs(order) do
            local row=found[n]
            if row then
                local lines=Q.objectives(row)
                if not lines then return done(nil,"Quest changed. Refresh.") end
                for _,line in ipairs(lines) do
                    if not line.done then row.focus=line break end
                end
                if row.state=="Complete" then row.focus=nil end
            end
            rows[#rows+1]=row or {id=n,absent=true,label=F.T("Quest").." "..n,state="Unavailable"}
        end
        done(rows,count>limit and "Partial scan. First 400 log slots only." or nil)
    end
    batch()
end
function Q.pick(rows,v)
    local selected={}
    for _,r in ipairs(rows or {}) do
        if #selected>=v.watchCount then break end
        if not r.absent and (v.watchFilter=="All" or r.state=="In progress") then selected[#selected+1]=r end
    end
    return selected
end
function Q.status(r)
    local a=r.focus
    return a and a.max and (a.n.."/"..a.max) or F.T(r.state)
end
-- Truncate at a UTF-8 character boundary. Keep status visible first.
function Q.short(s,limit)
    if #s<=limit then return s end
    while limit>0 and s:byte(limit+1)>=128 and s:byte(limit+1)<192 do limit=limit-1 end
    return s:sub(1,limit).."…"
end
local function clear()
    Q.rows,Q.message=nil,nil
    R.emit("@watch")
end
local function refresh(o)
    R.cancel(o,"favoriteLog")
    clear()
    R.schedule(o,"favoriteLog",2,function()
        Q.start(o,function(rows,msg) Q.rows,Q.message=rows,msg R.emit("@watch") end)
    end)
end
R.register("QuestWatch",{world=true,wanted=function() return F.current.watchCount>0 end,start=function(o)
    for _,event in ipairs({"QUEST_LOG_UPDATE","@journal","PLAYER_ENTERING_WORLD"}) do
        R.on(o,event,function() refresh(o) end)
    end
    refresh(o)
end,stop=function() Q.rows,Q.message=nil,nil end})

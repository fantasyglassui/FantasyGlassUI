-- Transactional, bounded Studio layout draft editing. No live frame movement or timers.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,B,S,D=ns.nextRuntime,ns.nexusStorage,ns.fantasy15,ns.integrationData
local L={};ns.nexusLayout=L
local function copy(v)return S.clean(v)end
function L.valid(d)return not R.inCombat() and d and B.sameOwner(d.context) end
function L.begin(N,key)
 if R.inCombat() then return nil,'outside combat only' end
 local v=N.loadLayout(key);if not v then return nil,'unknown layout' end
 return {context=B.captureOwner(),take=B.newConfirmation(),key=key,root=ns.root,db=ns.db,profile=ns.profile,original=copy(v.panels),panels=copy(v.panels),undo={},redo={},selected={},snap=false,collision=false}
end
function L.current(d)if L.valid(d)then return copy(d.panels)end end
local function push(t,v)if #t>=20 then table.remove(t,1)end;t[#t+1]=v end
local function change(d,p)
 local v=S.workbench.validate(p);if not v then return nil,'invalid layout' end
 if d.collision and #S.overlaps(v)>0 then return nil,'panel overlap' end
 if D.equal(v,d.panels)then return true end
 push(d.undo,d.panels);d.redo={};d.panels=v;return true
end
local function find(p,id)for i,v in ipairs(p)do if v.id==id then return v,i end end end
local function clamp(x,lo,hi)return math.max(lo,math.min(hi,x))end
local function snap(d,x)if d.snap and R.ask(IsShiftKeyDown)~=true then return math.floor(x*50+.5)/50 end;return x end
function L.options(d,s,c)if not L.valid(d)or type(s)~='boolean'or type(c)~='boolean'then return nil,'invalid options'end;d.snap=s;d.collision=c;return true end
function L.select(d,k)if not L.valid(d)or not B.id(k)or not find(d.panels,k)then return nil,'unknown panel'end;d.selected[k]=not d.selected[k] or nil;return true end
function L.move(d,k,x,y)
 if not L.valid(d)or not B.id(k)or not B.number(x,0,1)or not B.number(y,0,1)then return nil,'invalid edit'end
 local p=copy(d.panels);local v=find(p,k);if not v then return nil,'unknown panel'end
 local dx,dy=snap(d,x)-v.x,snap(d,y)-v.y;local loX,hiX,loY,hiY=-1,1,-1,1
 local function member(q)return q.id==k or (d.selected[k] and d.selected[q.id])end
 for _,q in ipairs(p)do if member(q)then loX=math.max(loX,-q.x);hiX=math.min(hiX,1-q.x-q.w);loY=math.max(loY,-q.y);hiY=math.min(hiY,1-q.y-q.h)end end
 dx,dy=clamp(dx,loX,hiX),clamp(dy,loY,hiY)
 for _,q in ipairs(p)do if member(q)then q.x=clamp(q.x+dx,0,1-q.w);q.y=clamp(q.y+dy,0,1-q.h)end end
 return change(d,p)
end
function L.resize(d,k,w,h)
 if not L.valid(d)or not B.id(k)or not B.number(w,.12,1)or not B.number(h,.12,1)then return nil,'invalid resize'end
 local p=copy(d.panels);local v=find(p,k);if not v then return nil,'unknown panel'end
 v.w,v.h=clamp(snap(d,w),.12,1),clamp(snap(d,h),.12,1);v.x=math.min(v.x,1-v.w);v.y=math.min(v.y,1-v.h);return change(d,p)
end
function L.align(d,k,edge)
 if not L.valid(d)or not B.id(k)or not R.string(edge)then return nil,'invalid alignment'end
 local v=find(d.panels,k);if not v then return nil,'unknown panel'end
 local x,y=v.x,v.y;if edge=='left'then x=0 elseif edge=='right'then x=1-v.w elseif edge=='top'then y=0 elseif edge=='bottom'then y=1-v.h elseif edge=='center'then x,y=(1-v.w)/2,(1-v.h)/2 else return nil,'unknown alignment'end
 return L.move(d,k,x,y)
end
function L.history(d,direction)
 if not L.valid(d)then return nil,'no current draft'end
 local a,b;if direction=='undo'then a,b=d.undo,d.redo elseif direction=='redo'then a,b=d.redo,d.undo else return nil,'invalid history'end
 if #a==0 then return nil,'history empty'end
 push(b,d.panels);d.panels=table.remove(a);d.selected={};return true
end
function L.insert(d,key,newID)
 if not L.valid(d)or not B.id(key)or #d.panels>=16 then return nil,'invalid component or full draft'end
 local v=B.checkedRecord('components',key);if not B.plain(v)then return nil,'unknown component'end
 local p=copy(d.panels);if not newID then for i=1,16 do local candidate='panel'..i;if not find(p,candidate)then newID=candidate;break end end end
 if not B.id(newID)or find(p,newID)then return nil,'duplicate or invalid panel'end
 v.id=newID;p[#p+1]=v;return change(d,p)
end
function L.remove(d,k)
 if not L.valid(d)or not B.id(k)or #d.panels<=1 then return nil,'retain at least one panel'end
 local p=copy(d.panels);local _,i=find(p,k);if not i then return nil,'unknown panel'end;table.remove(p,i);local ok,e=change(d,p);if ok then d.selected[k]=nil end;return ok,e
end
function L.commit(N,d,confirm)
 if confirm==nil or not d or type(d.take)~='function' then return nil,'confirmation or current draft required'end
 local take=d.take;d.take=nil
 if not take() or not L.valid(d) or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired'end
 local current=N.loadLayout(d.key);if not current or not D.equal(current.panels,d.original)then return nil,'stale layout'end
 if d.collision and #S.overlaps(d.panels)>0 then return nil,'panel overlap'end
 return N.saveLayout(d.key,d.panels)
end

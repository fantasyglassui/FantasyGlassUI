-- Visual layout designer and theme animation preview. Own, non-secure frames only.
local _,ns=...; local H,R,S,A=ns.roadmap,ns.nextRuntime,ns.fantasy15,ns.api
local W={}; S.workbench=W
local function T(s) return ns.Tr and ns:Tr(s) or s end
local function store() return S.store('workbench') end
local function bound(v,a,b) return math.max(a,math.min(b,v)) end
local widgets={fps='Frame rate',gold='Gold',bags='Free bag slots',clock='Session time'}
W.widgets=widgets
function W.validate(panels)
    if type(panels)~='table' or #panels<1 or #panels>16 then return nil,'Invalid layout' end
    local out,seen={},{}
    for _,p in ipairs(panels) do
        if type(p)~='table' or not H.key(p.id) or seen[p.id] or not widgets[p.kind] or not H.num(p.x,0,1) or not H.num(p.y,0,1) or not H.num(p.w,.12,1) or not H.num(p.h,.12,1) or p.x+p.w>1.000001 or p.y+p.h>1.000001 then return nil,'Invalid layout' end
        seen[p.id]=true; out[#out+1]={id=p.id,kind=p.kind,x=p.x,y=p.y,w=p.w,h=p.h}
    end
    return out
end
function W.default() return {{id='fps',kind='fps',x=.04,y=.04,w=.28,h=.24},{id='bags',kind='bags',x=.36,y=.04,w=.28,h=.24}} end
function W.load() local s=store(); return s and W.validate(s.layout) or W.default() end
function W.save(p)
    if R.inCombat() then return nil,'Outside combat only' end
    local v,e=W.validate(p); if not v then return nil,e end
    local s=store(); if not s then return nil,'Unavailable' end
    s.previous=W.load(); s.layout=v; return true
end
function W.undo() local s=store(); if not s or not s.previous then return nil,'Unavailable' end; return W.save(s.previous) end
local sessionStart=R.now()
local function metrics(kind)
    if kind=='fps' then local n=R.number(R.ask(GetFramerate)); return n and ('%.0f'):format(n) end
    if kind=='gold' then local n=R.number(R.ask(GetMoney)); return n and ('%.2f'):format(n/10000) end
    if kind=='clock' then return ('%d'):format(math.floor(math.max(0,R.now()-sessionStart)/60)) end
    if kind=='bags' then local fn=C_Container and C_Container.GetContainerNumFreeSlots; local n=0; for b=0,4 do local v=R.number(R.ask(fn,b)); if not v then return nil end; n=n+v end; return tostring(n) end
end
local modes={none=true,fade=true,glow=true}
function W.validateAnimation(v)
    if type(v)~='table' or not modes[v.mode] or not H.num(v.duration,.5,5) or not H.num(v.opacity,.35,1) then return nil,'Invalid animation' end
    return {mode=v.mode,duration=v.duration,opacity=v.opacity}
end
function W.animation(v)
    local s=store(); if not s then return nil,'Unavailable' end
    if v then if R.inCombat() then return nil,'Outside combat only' end; local a,e=W.validateAnimation(v); if not a then return nil,e end; s.animation=a end
    return W.validateAnimation(s.animation) or {mode='none',duration=1,opacity=.7}
end
local owned=setmetatable({},{__mode='k'})
local function frame(parent,w,h,title)
    local f=CreateFrame('Frame',nil,parent,ns.template); f:SetSize(w,h); A.Style(f); f:SetClampedToScreen(true)
    local t=f:CreateFontString(nil,'OVERLAY'); A.StyleText(t,12,true); t:SetPoint('TOPLEFT',8,-8); t:SetPoint('TOPRIGHT',-8,-8); t:SetText(T(title)); f.title=t; owned[f]=true; return f
end
local function button(parent,text,x,y,fn,w)
    local b=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate'); b:SetSize(w or 90,24); b:SetPoint('TOPLEFT',x,y); b:SetText(T(text)); b:SetScript('OnClick',function() if not R.inCombat() then fn() end end); return b
end
local function label(parent,text,x,y)
    local t=parent:CreateFontString(nil,'OVERLAY'); A.StyleText(t,12); t:SetPoint('TOPLEFT',x,y); t:SetText(T(text)); return t
end
local function canEdit(f) return owned[f] and R.frameWritable(f) end
local function canClean(f) return owned[f] and R.frameWritable(f,true) end
local function close(f) local b=CreateFrame('Button',nil,f,'UIPanelCloseButton'); b:SetPoint('TOPRIGHT'); b:SetScript('OnClick',function() if canClean(f) then f:Hide() end end) end
local designer,canvas,dashboard,preview,previewAnim,rows,draft,selected,status,anim
local function stopAnimation(f)
    if not f or not canClean(f) then return end
    if f.fguiAnim then f.fguiAnim:Stop() end; f:SetAlpha(1)
end
local function motionAllowed() return not (ns.db and (ns.db.reduceMotion or ns.db.safeFlash)) and not R.inCombat() end
local function play(f,v)
    if not v then return end
    if not owned[f] then return end; stopAnimation(f)
    if not canEdit(f) or not motionAllowed() or v.mode=='none' then return end
    if not f.fguiAnim then local g=f:CreateAnimationGroup(); local a=g:CreateAnimation('Alpha'); a:SetOrder(1); a:SetSmoothing('IN_OUT'); f.fguiAnim=g; f.fguiAlpha=a end
    f.fguiAlpha:SetFromAlpha(v.opacity); f.fguiAlpha:SetToAlpha(1); f.fguiAlpha:SetDuration(v.duration); f.fguiAnim:SetLooping(v.mode=='glow' and 'BOUNCE' or 'NONE'); f.fguiAnim:Play()
end
local function position(f,p,host)
    if not canEdit(f) or not R.frameWritable(host) then return false end
    local w,h=R.number(R.frameRead(host,'GetWidth')),R.number(R.frameRead(host,'GetHeight')); if not w or not h or w<=0 or h<=0 then return false end
    f:ClearAllPoints(); f:SetPoint('TOPLEFT',host,'TOPLEFT',p.x*w,-p.y*h); f:SetSize(p.w*w,p.h*h); return true
end
local function panel(host,pool,i)
    if pool[i] then return pool[i] end
    local f=frame(host,100,80,''); f.value=label(f,'',8,-30); pool[i]=f; return f
end
local dashRows={}; local cancelDash
local function updateDash()
    if not dashboard or not canEdit(dashboard) or R.boolean(R.frameRead(dashboard,'IsShown'))~=true then return end
    for _,f in ipairs(dashRows) do if canEdit(f) and R.boolean(R.frameRead(f,'IsShown'))==true then f.value:SetText(metrics(f.kind) or T('Unavailable')); if not motionAllowed() then stopAnimation(f) end end end
end
function W.dashboard()
    if R.inCombat() then return nil,'Outside combat only' end
    if not dashboard then dashboard=frame(UIParent,600,350,'Fantasy dashboard'); dashboard:SetPoint('CENTER',0,-180); close(dashboard); dashboard.host=CreateFrame('Frame',nil,dashboard); dashboard.host:SetSize(576,300); dashboard.host:SetPoint('TOPLEFT',12,-38)
        dashboard:SetScript('OnHide',function() if cancelDash then cancelDash(); cancelDash=nil end; for _,f in ipairs(dashRows) do stopAnimation(f) end end)
    end
    if not canEdit(dashboard) or not R.frameWritable(dashboard.host) then return nil,'Unavailable' end
    for _,f in ipairs(dashRows) do if not canEdit(f) then return nil,'Unavailable' end end
    for _,f in ipairs(dashRows) do f:Hide(); stopAnimation(f) end
    for i,p in ipairs(W.load()) do local f=panel(dashboard.host,dashRows,i); f.kind=p.kind; f.title:SetText(T(widgets[p.kind])); if position(f,p,dashboard.host) then f:Show(); play(f,W.animation()) else f:Hide() end end
    dashboard:Show(); updateDash(); if not cancelDash then cancelDash=R.every('studio:metrics',1,updateDash,true) end; return true
end
local function render()
    if not canEdit(designer) or not R.frameWritable(canvas) then return end
    for _,f in ipairs(rows) do if not canEdit(f) then return end end
    for _,f in ipairs(rows) do f:Hide() end
    for i,p in ipairs(draft) do
        local f=panel(canvas,rows,i); f.title:SetText(T(widgets[p.kind])); f.value:SetText(p.id); f.index=i; if not position(f,p,canvas) then return end; f:Show(); f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag('LeftButton')
        f:SetScript('OnMouseDown',function(self) selected=self.index end)
        f:SetScript('OnDragStart',function(self) if canEdit(self) then selected=self.index; self:StartMoving() end end)
        f:SetScript('OnDragStop',function(self) if not canClean(self) then return end; self:StopMovingOrSizing(); if not canEdit(self) or not R.frameWritable(canvas) then return end; local q=draft[self.index]; local l,t,cl,ct=R.number(R.frameRead(self,'GetLeft')),R.number(R.frameRead(self,'GetTop')),R.number(R.frameRead(canvas,'GetLeft')),R.number(R.frameRead(canvas,'GetTop')); local w,h=R.number(R.frameRead(canvas,'GetWidth')),R.number(R.frameRead(canvas,'GetHeight')); if q and l and t and cl and ct and w and h and w>0 and h>0 then q.x=bound((l-cl)/w,0,1-q.w); q.y=bound((ct-t)/h,0,1-q.h) end; render() end)
        if not f.handle then local h=CreateFrame('Button',nil,f); h:SetSize(20,20); h:SetPoint('BOTTOMRIGHT'); h:SetNormalTexture('Interface\\Buttons\\UI-Panel-MinimizeButton-Up'); h:RegisterForDrag('LeftButton'); f.handle=h
            h:SetScript('OnDragStart',function() if canEdit(f) and R.frameWritable(canvas) then local w,h=R.number(R.frameRead(canvas,'GetWidth')),R.number(R.frameRead(canvas,'GetHeight')); if not w or not h or w<=0 or h<=0 then return end; selected=f.index; f:SetResizable(true); f:SetResizeBounds(w*.12,h*.12,w,h); f:StartSizing('BOTTOMRIGHT') end end)
            h:SetScript('OnDragStop',function() if not canClean(f) then return end; f:StopMovingOrSizing(); if not canEdit(f) or not R.frameWritable(canvas) then return end; local q=draft[f.index]; local w,h=R.number(R.frameRead(f,'GetWidth')),R.number(R.frameRead(f,'GetHeight')); local cw,ch=R.number(R.frameRead(canvas,'GetWidth')),R.number(R.frameRead(canvas,'GetHeight')); if q and w and h and cw and ch and cw>0 and ch>0 then q.w=bound(w/cw,.12,1-q.x); q.h=bound(h/ch,.12,1-q.y) end; render() end)
        end
    end
    local collisions=0; for i,p in ipairs(draft) do for j=i+1,#draft do local q=draft[j]; if p.x<q.x+q.w and q.x<p.x+p.w and p.y<q.y+q.h and q.y<p.y+p.h then collisions=collisions+1 end end end
    status:SetText(T('Overlaps')..': '..collisions)
end
-- Existing shared list windows retain their own drag behavior; the studio only
-- enables a bounded resize grip and a one-shot cosmetic fade on explicit request.
local listAnimations=setmetatable({},{__mode='k'})
function W.previewList(key)
    local f=ns.ListStudioFrame and ns.ListStudioFrame(key); if not f or not motionAllowed() then return false end
    local v=W.animation(); if not v or v.mode=='none' then return false end
    local a=listAnimations[f]
    if not a then local g=f:CreateAnimationGroup(); local alpha=g:CreateAnimation('Alpha'); alpha:SetOrder(1); alpha:SetSmoothing('IN_OUT'); a={g=g,alpha=alpha}; listAnimations[f]=a end
    a.g:Stop(); a.alpha:SetFromAlpha(v.opacity); a.alpha:SetToAlpha(1); a.alpha:SetDuration(v.duration); a.g:SetLooping('NONE'); a.g:Play(); return true
end
function W.existing()
    if R.inCombat() or not ns.ListStudioEntries or not ns.ShowList then return end
    local rows={}
    for _,v in ipairs(ns.ListStudioEntries()) do local key=v.key; rows[#rows+1]={left=v.title,click=function(button) if button=='RightButton' then W.previewList(key) else ns:EditListWindow(key) end end,tip={T('Click to edit window'),T('Right-click to preview fade')}} end
    return ns:ShowList('FGListStudio','Existing tool windows',rows,'Open a tool first. Only addon-owned list windows can be edited.',540,360)
end
function W.show()
    if R.inCombat() then return nil,'Outside combat only' end
    if not designer then
        designer=frame(UIParent,660,470,'Visual interface designer'); designer:SetPoint('CENTER'); designer:SetFrameStrata('DIALOG'); close(designer); rows={}
        canvas=CreateFrame('Frame',nil,designer,ns.template); canvas:SetSize(620,310); canvas:SetPoint('TOPLEFT',20,-70); A.Style(canvas); canvas:SetClipsChildren(true)
        status=label(designer,'Overlaps',20,-393)
        for i,k in ipairs({'fps','gold','bags','clock'}) do local kind=k; button(designer,widgets[k],20+(i-1)*155,-38,function() if #draft<16 then local id=1; local used={}; for _,p in ipairs(draft) do used[p.id]=true end; while used['panel'..id] do id=id+1 end; draft[#draft+1]={id='panel'..id,kind=kind,x=.05,y=.35,w=.25,h=.24}; selected=#draft; render() end end,145) end
        button(designer,'Remove',20,-425,function() if selected and #draft>1 then table.remove(draft,selected); selected=nil; render() end end)
        button(designer,'Reset',120,-425,function() draft=W.default(); selected=nil; render() end)
        button(designer,'Undo',220,-425,function() if W.undo() then draft=W.load(); render() end end)
        button(designer,'Save',320,-425,function() local ok,e=W.save(draft); status:SetText(T(ok and 'Saved' or e or 'Unavailable')); if ok and dashboard and R.boolean(R.frameRead(dashboard,'IsShown'))==true then W.dashboard() end end)
        button(designer,'Dashboard',420,-425,W.dashboard,105); button(designer,'Tools',535,-425,W.existing,105)
        designer:SetScript('OnHide',function() for _,f in ipairs(rows) do if canClean(f) then f:StopMovingOrSizing() end end end)
    end
    draft=W.load(); selected=nil; render(); designer:Show(); return true
end
function W.showAnimation()
    if R.inCombat() then return nil,'Outside combat only' end
    if not preview then
        preview=frame(UIParent,450,285,'Theme animation studio'); preview:SetPoint('CENTER'); preview:SetFrameStrata('DIALOG'); close(preview)
        previewAnim=frame(preview,380,75,'Animation preview'); previewAnim:SetPoint('TOPLEFT',25,-42)
        local function adjust(key,delta,min,max) anim[key]=bound(anim[key]+delta,min,max); preview.settings:SetText(T('Duration')..': '..('%.1f'):format(anim.duration)..'  '..T('Opacity')..': '..('%.2f'):format(anim.opacity)); play(previewAnim,anim) end
        for i,k in ipairs({'none','fade','glow'}) do local mode=k; button(preview,({none='None',fade='Fade',glow='Glow'})[k],20+(i-1)*130,-130,function() anim.mode=mode; play(previewAnim,anim) end,120) end
        preview.settings=label(preview,'',20,-168)
        button(preview,'Duration -',20,-191,function() adjust('duration',-.5,.5,5) end); button(preview,'Duration +',120,-191,function() adjust('duration',.5,.5,5) end)
        button(preview,'Opacity -',220,-191,function() adjust('opacity',-.1,.35,1) end); button(preview,'Opacity +',320,-191,function() adjust('opacity',.1,.35,1) end)
        button(preview,'Preview',20,-240,function() play(previewAnim,anim) end); button(preview,'Save',120,-240,function() W.animation(anim); if dashboard and R.boolean(R.frameRead(dashboard,'IsShown'))==true then W.dashboard() end end)
        preview:SetScript('OnHide',function() stopAnimation(previewAnim) end)
        preview:SetScript('OnUpdate',function() if canClean(previewAnim) and not motionAllowed() and previewAnim.fguiAnim and R.boolean(R.frameRead(previewAnim.fguiAnim,'IsPlaying'))==true then stopAnimation(previewAnim) end end)
    end
    anim=W.animation(); preview.settings:SetText(T('Duration')..': '..('%.1f'):format(anim.duration)..'  '..T('Opacity')..': '..('%.2f'):format(anim.opacity)); preview:Show(); play(previewAnim,anim); return true
end
-- Stop cosmetic motion and editing on combat entry; no protected frames are manipulated.
R.subscribe('studio:combat','PLAYER_REGEN_DISABLED',function() if designer and canClean(designer) then designer:Hide() end; if preview and canClean(preview) then preview:Hide() end; for _,f in ipairs(dashRows) do stopAnimation(f) end; for f,a in pairs(listAnimations) do if R.frameWritable(f,true) then a.g:Stop() end end end)
A.RegisterCommand('studio',W.show,'Visual interface designer'); A.RegisterCommand('animation',W.showAnimation,'Theme animation studio'); A.RegisterCommand('studiodash',W.dashboard,'Fantasy dashboard')
A.RegisterToolWindow('Visual interface designer',W.show,{id='fgui:studio',category='The add-on itself'}); A.RegisterToolWindow('Theme animation studio',W.showAnimation,{id='fgui:animation',category='The add-on itself'})

A.RegisterCommand('studiotools',W.existing,'Edit existing tool windows')

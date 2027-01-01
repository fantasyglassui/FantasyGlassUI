-- List-based graphical controls for existing advisory services. No timers or saved schema.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,B=ns.nextRuntime,ns.nexusStorage
local U={};ns.nexusActions=U
local generation=0
local hooked=setmetatable({}, {__mode='k'})
local activeWindow
local valueWindow, valueInput, valueLabel, valueCommit
local function closeValue()
    valueCommit=nil
    if valueWindow and R.ask(R.field(valueWindow,"IsShown"),valueWindow)==true then valueWindow:Hide() end
end
local function T(s) return ns:Tr(s) end
local function row(l,r,fn) return {left=T(l),right=r,click=fn} end
function U.invalidate() generation=generation+1;activeWindow=nil;closeValue() end
-- Explicit review screens: every exit consumes the same ticket, including cancel.
-- Regular browsing remains repeatable. Titles are internal, before translation.
local singleUse={
    ['Confirm layout activation']=true,['Confirm snapshot removal']=true,['Confirm theme copy']=true,['Confirm theme snapshot']=true,
    ['Component change preview']=true,['Dashboard change preview']=true,['Design preset review']=true,['Preset change preview']=true,
    ['Confirm objective changes']=true,['Confirm preview appearance']=true,['Recipe preview']=true,['Recipe replacement preview']=true,
    ['Review alternative recipe']=true,['Review contrast profile']=true,['Review economy report changes']=true,['Session feature preview']=true,
    ['Confirm optimized recipe graph']=true,['Conflict resolution preview']=true,['Review independent profile']=true,['Profile recovery preview']=true,
    ['Confirm economy quarantine']=true,['Confirm economy archive repair']=true,['Route edit preview']=true,['Confirm preset changes']=true,['Confirm design preset']=true,['Review dashboard changes']=true,
    ['Confirm saved feature preference']=true,['Confirm saved feature startup']=true,
    ['Confirm clear startup preferences']=true,['Confirm lowest-cost recipe']=true,
    ['Confirm recipe selection']=true,['Confirm alternative removal']=true,
    ['Review accessibility preferences']=true,['Confirm market monitor']=true,
    ['Confirm target removal']=true,['Confirm notice removal']=true,
    ['Save elapsed travel time']=true,['Cancel stopwatch']=true,
    ['Confirm layout save']=true,['Confirm usage history change']=true,
    ['Confirm note removal']=true,['Route observation preview']=true,
    ['Review sample removal']=true,['Recovery preview']=true,
    ['Quarantine removal preview']=true,['Notice retention preview']=true,
    ['Create objective graph']=true,['Create preparation checklist']=true,['Review preparation changes']=true,['Remove objective graph']=true,
    ['Confirm scenario action']=true,['Import cached auction price']=true,
    ['Review report price import']=true,
}
function U.show(title,rows)
    if R.inCombat() then return false end
    U.invalidate();local token=generation;local window,shownSeq
    local owner=B.captureOwner();local take=singleUse[title] and B.newConfirmation()
    local rendered={};for k,v in pairs(rows) do rendered[k]=v end
    for i,source in ipairs(rows) do local r={};for k,v in pairs(source) do r[k]=v end;rendered[i]=r;if r.click then
        local fn=r.click;r.click=function(...)
            if not window or token~=generation or R.inCombat() or not B.sameOwner(owner) then return false end
            if type(window)=='table' and (R.ask(R.field(window,'IsShown'),window)~=true or R.field(window,'suiShownSeq')~=shownSeq) then return false end
            if take and not take() then return false end
            return fn(...)
        end
    end end
    if ns.nexusView then ns.nexusView.hide() end
    window=ns:ShowList('FGNexusWorkbench',T(title),rendered,T('Nexus workbench: local advisory tools'),660,440)
    if type(window)=='table' then
        shownSeq=R.field(window,'suiShownSeq');activeWindow=window
        if not hooked[window] and type(R.field(window,'HookScript'))=='function' then
            -- Invalidate logically on hide; do not mutate frames from an OnHide callback.
            window:HookScript('OnHide',function(f) if rawequal(f,activeWindow) then generation=generation+1;activeWindow=nil;valueCommit=nil end end);hooked[window]=true
        end
    end
    return window
end
function U.benchmark(a,command,say)
    local q=ns.nexusDiagnostics
    if a[2]=='sample' then local v,e=q.sample(a[3]);if not v then return say(nil,e) end;return U.show('Benchmark sample',{row('Sample',a[3]),row('Runtime callbacks',tostring(v.calls)),row('Addon memory KB',v.kb and string.format('%.1f',v.kb) or T('Unavailable')),row('Back',T('Open'),function()return command('benchmark')end)})
    elseif a[2]=='clear' then return say(q.clear(a[3],a[4]))
    elseif a[2]=='compare' then
        local v,e=q.compare(a[3],a[4]);if not v then return say(nil,e) end
        local rows={};for _,k in ipairs({'seconds','calls','ms','msPerSecond','callsPerSecond','errors','capacityDenials','jobs','subscriptions','callbackRecords','kb','fps'}) do rows[#rows+1]=row(k,v[k]~=nil and string.format('%.3f',v[k]) or T('Unavailable')) end
        rows[#rows+1]=row('Back',T('Open'),function()return command('benchmark')end);return U.show('Session benchmark (runtime counters only)',rows)
    end
    local rows={row('Capture start sample',T('Open'),function()return command('benchmark sample start')end),row('Capture finish sample',T('Open'),function()return command('benchmark sample finish')end),row('Compare samples',T('Open'),function()return command('benchmark compare start finish')end)}
    rows[#rows+1]=row('Capture named sample',T('Open'),function()return U.objectiveName('Sample name','',function(name)
        if q.read(name) then return say(nil,'sample already exists; choose a new name') end
        return command('benchmark sample '..name)
    end,say)end)
    local function directory()return command('benchmark')end
    local function detail(name)
        local original=q.read(name);if not original then return say(nil,'sample unavailable') end
        local r={row('Sample',name),row('Runtime callbacks',tostring(original.calls)),row('Timestamp',tostring(original.at))}
        for _,k in ipairs(q.names()) do local other=k;local v=q.read(other)
            if v and v.at>original.at then r[#r+1]=row('Compare with '..other,T('Open'),function()
                if not ns.integrationData.equal(q.read(name),original) or not ns.integrationData.equal(q.read(other),v) then return say(nil,'sample changed; reopen') end
                return command('benchmark compare '..name..' '..other)
            end) end
        end
        r[#r+1]=row('Remove sample',T('Preview'),function()
            return U.show('Review sample removal',{row('Sample',name),row('Confirm sample removal',T('Remove'),function()
                if not ns.integrationData.equal(q.read(name),original) then return say(nil,'sample changed; reopen') end
                local ok,e=q.clear(name,'CONFIRM');if not ok then return say(nil,e) end;return directory()
            end),row('Cancel',T('Back'),function()return detail(name)end)})
        end)
        r[#r+1]=row('Back',T('Open'),directory);return U.show('Session benchmark sample',r)
    end
    for _,k in ipairs(q.names()) do local name=k;rows[#rows+1]=row(name,T('Session sample'),function()return detail(name)end) end;return U.show('Session benchmark',rows)
end
function U.retention(a,command,say)
    if a[2]=='commit' then local n,e=B.prune(a[3]);if n==nil then return say(nil,e) end;return U.show('Notice retention',{row('Read notices removed',tostring(n)),row('Back',T('Open'),function()return command('retention')end)}) end
    if a[2]=='cancel' then B.cancelRetention();return command('retention') end
    if not a[2] then
        B.cancelRetention();local rows={};for _,d in ipairs({30,90,365}) do local days=d;rows[#rows+1]=row('Preview old read notices',tostring(days)..' '..T('Days'),function()return command('retention '..days)end) end;return U.show('Notice retention',rows)
    end
    local v,e=B.retention(tonumber(a[2]));if not v then return say(nil,e) end
    local rows={row('Eligible read notices',tostring(#v.keys)),row('Minimum age in days',tostring(v.days))};for _,k in ipairs(v.keys) do rows[#rows+1]={left=k,right=T('Eligible')} end
    if #v.keys>0 then rows[#rows+1]=row('Confirm removal of listed notices',T('Remove'),function()local n,err=B.prune('CONFIRM',v.token);if n==nil then return say(nil,err) end;return U.show('Notice retention',{row('Read notices removed',tostring(n)),row('Back',T('Open'),function()return command('retention')end)})end) end
    rows[#rows+1]=row('Cancel',T('Back'),function()return command('retention cancel')end);return U.show('Notice retention preview',rows)
end
function U.recovery(a,N,say)
    if a[2]=='commit' then return say(N.recoveryCommit(a[3],a[4])) end
    if a[2]=='cancel' then N.recoveryCancel();return N.command('recovery') end
    if a[2]=='quarantine' then
        local v,e=N.quarantinePreview(a[3]);if not v then return say(nil,e) end
        return U.show('Quarantine removal preview',{{left=v.name,right=tostring(v.nodes)..' nodes'},row('Text bytes',tostring(v.textBytes)),row('Integrity token',v.digest),row('Healthy live data and verified backup retained','Permanent removal of damaged copy only'),row('Confirm permanent quarantine removal',T('Remove'),function()local ok,err=N.quarantineCommit(v.name,'CONFIRM',v.token);if not ok then return say(nil,err) end;return N.command('recovery')end),row('Cancel',T('Back'),function()return N.command('recovery cancel')end)})
    end
    if a[2]=='preview' then
        local v,e=N.recoveryPreview(a[3]);if not v then return say(nil,e) end
        local rows={{left=v.name,right=tostring(v.before)..' -> '..v.after},row('Verified',tostring(v.verified)),row('Confirm restore',T('Restore'),function()local ok,err=N.recoveryCommit(v.name,'CONFIRM',v.token);if not ok then return say(nil,err) end;return N.command('recovery')end),row('Cancel',T('Back'),function()return N.command('recovery cancel')end)}
        if v.quarantine then rows[#rows+1]=row('Damaged data preserved',T('Quarantine; verified backup retained')) end
        return U.show('Recovery preview',rows)
    end
    N.recoveryCancel();local rows={};for _,v in ipairs(N.recoveryBrowser()) do local name=v.name;local fn;if ((v.current=='Healthy' or v.current=='Missing') and (v.backup=='Verified' or v.backup=='Unverified')) or (v.current=='Malformed' and v.backup=='Verified') then fn=function()return N.command('recovery preview '..name)end end;rows[#rows+1]={left=name,right=T(v.current)..' / '..T(v.backup)..(v.quarantined and ' / '..T('Quarantine occupied') or ''),click=fn} end
    for _,v in ipairs(N.recoveryBrowser()) do local name=v.name;if v.quarantined and v.current=='Healthy' and v.backup=='Verified' then rows[#rows+1]=row('Inspect quarantine: '..name,T('Open'),function()return N.command('recovery quarantine '..name)end) end end
    rows[#rows+1]=row('Recover individual profile',T('Open'),function()return U.profileRecovery(say)end)
    return U.show('Data recovery',rows)
end

function U.profileRecovery(say)
    local Q=ns.nexusProgress;Q.cancelProfileRecovery();local rows={}
    for _,v in ipairs(Q.recoveryProfiles()) do local kind,name=v.kind,v.name;rows[#rows+1]=row(name,kind,function()
        local target;local profiles=R.field(ns.root,'profiles');if not B.plain(profiles) then return say(nil,'profiles unavailable') end
        for i=1,128 do local candidate='Nexus-recovered-'..i;if R.readable(rawget(profiles,candidate)) and rawget(profiles,candidate)==nil then target=candidate;break end end
        if not target then return say(nil,'no free recovery name') end
        local preview,e=Q.recoverProfilePreview(kind,name,target);if not preview then return say(nil,e) end
        local review={row('New inactive profile',target),row('Source backup',kind..' / '..name)}
        for _,k in ipairs(preview.repairs) do review[#review+1]=row(k,T('Replace invalid setting type with default')) end
        review[#review+1]=row('Confirm profile recovery',T('Create copy'),function()local ok,err=Q.recoverProfileCommit(preview.token,'CONFIRM');if not ok then return say(nil,err) end;return U.profileRecovery(say)end)
        review[#review+1]=row('Cancel',T('Back'),function()return U.profileRecovery(say)end)
        return U.show('Profile recovery preview',review)
    end) end
    return U.show('Recover individual profile',rows)
end

-- Configuration editors use the existing draft journal, never write active settings.
local D=ns.integrationData
local function unchanged(root,db,section,key,expected)
    local actual,err=B.checkedRecord(section,key)
    return not err and rawequal(root,ns.root) and rawequal(db,ns.db) and D.equal(actual,expected)
end
-- One reusable themed editor; no active profile writes and no retained callbacks after closing.
local function openValue(setting,v,commit,say,parse,limit)
    limit=limit or 128
    if R.inCombat() then return false end
    local K=R.kit
    if not valueWindow then
        local ok=pcall(function()
            local f=K.window('NexusDraftValue',440,160,'Edit draft value')
            local label=K.text(f,12);label:SetPoint('TOPLEFT',16,-42)
            local input=K.edit(f,408,26);input:SetPoint('TOPLEFT',16,-66);input:SetMaxLetters(128)
            local function apply()
                if R.inCombat() or not valueCommit or R.ask(R.field(f,'IsShown'),f)~=true then return false end
                local current=valueCommit
                local ok,err=current(R.ask(R.field(input,'GetText'),input))
                -- A successful commit cannot be replayed; do not close a new editor opened by it.
                if ok and valueCommit==current then closeValue() end
                return ok,err
            end
            local save=K.button(f,'Save draft',140,26,apply);save:SetPoint('BOTTOMLEFT',16,16)
            local cancel=K.button(f,'Cancel',100,26,function()closeValue()end);cancel:SetPoint('BOTTOMRIGHT',-16,16)
            K.onEdit(input,'OnEnterPressed',apply)
            K.onEdit(input,'OnEscapePressed',function()closeValue()end)
            f:HookScript('OnHide',function()valueCommit=nil end)
            valueWindow,valueInput,valueLabel=f,input,label
            f:Hide()
        end)
        if not ok then return say(nil,'value editor unavailable') end
    end
    closeValue();local token=generation;local owner=B.captureOwner()
    local rule=not parse and B.settingConstraint(setting)
    valueInput:SetMaxLetters(limit)
    valueLabel:SetText(rule and rule.min and (T(setting)..' ('..rule.min..'–'..rule.max..', '..T('integer')..')') or T(setting));valueInput:SetText(tostring(v))
    valueCommit=function(text)
        if token~=generation or R.inCombat() or not B.sameOwner(owner) then closeValue();return false end
        if not R.string(text) or #text>limit then return say(nil,'invalid setting value') end
        if parse then
            local new,err=parse(text);if new==nil then return say(nil,err or 'invalid value') end
            return commit(new)
        end
        local new
        if type(v)=='number' then new=R.number(tonumber(text))
        elseif type(v)=='string' then new=ns.roadmap.str(text,128) end
        if new==nil or not B.settingAllowed(setting,new) then return say(nil,'invalid setting value or outside supported range') end
        return commit(new)
    end
    valueWindow:Show();return true
end
function U.objectiveName(label,value,commit,say)
    return openValue(label,value,commit,say,function(text)
        if not B.id(text) then return nil,'use letters, digits, hyphens or underscores' end;return text
    end)
end
function U.contrastChannel(label,value,commit,say)
    return openValue(label,value,commit,say,function(text)
        local n=R.number(tonumber(text));if not n or n<0 or n>1 then return nil,'color channel must be between 0 and 1' end;return n
    end)
end
function U.routeValue(label,value,lo,hi,commit,say)
    return openValue(label,value,commit,say,function(text)
        if lo==nil then return ns.roadmap.str(text,80) end
        local n=R.number(tonumber(text));if not n or n<lo or n>hi then return nil,'value outside supported range' end;return n
    end)
end
function U.noteText(label,value,commit,say)
    return openValue(label,value,commit,say,function(text)return ns.roadmap.str(text,160)end,160)
end
function U.recipeNumber(label,value,commit,say)
    return openValue(label,value,commit,say,function(text)
        local n=R.number(tonumber(text));if not ns.roadmap.id(n) then return nil,'positive integer required' end;return n
    end)
end
function U.drafts(N,say,key,setting,page)
    if R.inCombat() then return false end
    local root,db=ns.root,ns.db
    local function back() return U.drafts(N,say) end
    if not key then
        local rows={row('Create new draft',T('Open'),function()
            if not rawequal(root,ns.root) or not rawequal(db,ns.db) then return say(nil,'profile changed; reopen editor') end
            local t=B.section('drafts',false) or {};for i=1,24 do local name='draft-'..i;if rawget(t,name)==nil then local ok,e=N.editDraft(name,{});if not ok then return say(nil,e) end;return U.drafts(N,say,name) end end;return say(nil,'draft limit')
        end)}
        for _,k in ipairs(B.keys('drafts')) do local name=k;rows[#rows+1]=row(name,T('Open'),function()return U.drafts(N,say,name)end)end
        return U.show('Settings drafts',rows)
    end
    local current=N.draft(key);if not B.plain(current) then return say(nil,'unknown or malformed draft') end
    local function safe()return unchanged(root,db,'drafts',key,current)end
    local function edit(k,v)
        if not safe() then return say(nil,'draft changed; reopen editor') end
        local copy=ns.fantasy15.clean(current);if not copy then return say(nil,'malformed draft') end
        copy[k]=v;local ok,e=N.editDraft(key,copy);if not ok then return say(nil,e) end
        return U.drafts(N,say,key)
    end
    if setting==false then
        if not B.plain(ns.defaults) then return say(nil,'settings unavailable') end
        local options={};for k,v in pairs(ns.defaults or {}) do if B.id(k) and R.readable(v) and (type(v)=='boolean' or R.number(v) or ns.roadmap.str(v,128)) and not (ns.NotShared and ns.NotShared(k)) and current[k]==nil then options[#options+1]=k end end;table.sort(options)
        page=math.max(1,math.min(math.ceil(#options/20),page or 1));local rows={row('Back',T('Open'),function()return U.drafts(N,say,key)end)}
        for i=(page-1)*20+1,math.min(page*20,#options) do local k=options[i];rows[#rows+1]=row(k,tostring(ns.defaults[k]),function()return edit(k,ns.defaults[k])end) end
        if page>1 then rows[#rows+1]=row('Previous page',T('Open'),function()return U.drafts(N,say,key,false,page-1)end)end
        if page*20<#options then rows[#rows+1]=row('Next page',T('Open'),function()return U.drafts(N,say,key,false,page+1)end)end
        return U.show('Add draft setting',rows)
    end
    if setting then
        local v=current[setting];if v==nil then return say(nil,'unknown setting')end
        local rows={row(setting,tostring(v)),row('Use default value',T('Edit'),function()local v=R.field(ns.defaults,setting);if v==nil then return say(nil,'default unavailable')end;return edit(setting,v)end),row('Remove from draft',T('Remove'),function()return edit(setting,nil)end)}
        local active=R.field(db,setting);if R.readable(active) and type(active)==type(v) then rows[#rows+1]=row('Use current value',tostring(active),function()return edit(setting,active)end)end
        if type(v)=='boolean' then rows[#rows+1]=row('Toggle draft value',tostring(not v),function()return edit(setting,not v)end)end
        local rule=B.settingConstraint(setting)
        if not B.settingAllowed(setting,v) then rows[#rows+1]=row('Unsupported saved value','Correct or remove before publishing') end
        if rule and rule.choices then
            for _,choice in ipairs(rule.choices) do local selected=choice;rows[#rows+1]=row('Choose '..tostring(selected),T('Edit'),function()return edit(setting,selected)end) end
        elseif type(v)=='number' or type(v)=='string' then rows[#rows+1]=row('Enter custom value',T('Edit'),function()
            if not safe() then return say(nil,'draft changed; reopen editor') end
            return openValue(setting,v,function(new)
                if not safe() then closeValue();return say(nil,'draft changed; reopen editor') end
                return edit(setting,new)
            end,say)
        end) end
        rows[#rows+1]=row('Back',T('Open'),function()return U.drafts(N,say,key)end);return U.show('Edit draft setting',rows)
    end
    local rows={row('Back',T('Open'),back),row('Add draft setting',T('Open'),function()return U.drafts(N,say,key,false)end)}
    rows[#rows+1]=row('Create independent profile',T('Review'),function()
        if not safe() then return say(nil,'draft changed; reopen editor') end
        local profiles=R.field(ns.root,'profiles');if not B.plain(profiles) then return say(nil,'profiles unavailable') end
        for i=1,64 do local name='Nexus-profile-'..i;if rawget(profiles,name)==nil then return U.publishDraft(N,say,key,name) end end
        return say(nil,'no available profile name')
    end)
    local history=N.draftHistoryCount(key)
    for _,direction in ipairs({'undo','redo'}) do local dir=direction;if history[dir]>0 then rows[#rows+1]=row(dir,tostring(history[dir]),function()if not safe() then return say(nil,'draft changed; reopen editor')end;local ok,e=N.draftHistory(key,dir,'CONFIRM');if not ok then return say(nil,e)end;if N.draft(key)==nil then return back()end;return U.drafts(N,say,key)end)end end
    local names={};for k in pairs(current)do names[#names+1]=k end;table.sort(names)
    for _,k in ipairs(names)do local name=k;rows[#rows+1]=row(name,tostring(current[name]),function()return U.drafts(N,say,key,name)end)end
    return U.show(T('Settings draft: ')..key,rows)
end
function U.layouts(N,say,key)
    if R.inCombat() then return false end
    local rows={};if not key then
        for _,k in ipairs(B.keys('layouts'))do local name=k;rows[#rows+1]=row(name,T('Open'),function()return U.layouts(N,say,name)end)end
        rows[#rows+1]=row('Save current layout',T('Open'),function()return N.scenarioDesk('layoutsave',function()return U.layouts(N,say)end)end)
        return U.show('Saved layouts',rows)
    end
    local v=N.loadLayout(key);if not v then return say(nil,'unknown layout')end
    local root,db=ns.root,ns.db;local expected=B.fetch('layouts',key)
    rows={row('Preview layout',T('Open'),function()return N.visualLayout(key)end),row('Edit layout',T('Open'),function()local ok,e=N.beginLayoutEdit(key);if not ok then return say(nil,e)end;return N.layoutEditor()end),row('Apply saved layout',T('Review'),function()
        if not unchanged(root,db,'layouts',key,expected)then return say(nil,'layout changed; reopen')end
        return U.show('Confirm layout activation',{row(key,tostring(#v.panels)..' panels'),row('Confirm apply',T('Apply'),function()if not unchanged(root,db,'layouts',key,expected)then return say(nil,'layout changed; reopen')end;local ok,e=N.applyLayout(key,'CONFIRM');if not ok then return say(nil,e)end;return U.layouts(N,say,key)end),row('Cancel',T('Back'),function()return U.layouts(N,say,key)end)})
    end),row('Back',T('Open'),function()return U.layouts(N,say)end)}
    return U.show(T('Saved layout: ')..key,rows)
end

function U.themes(N,say,key)
    if R.inCombat() then return false end
    local rows={};local versions=N.themeVersions()
    if not key then
        local root,db,profile=ns.root,ns.db,ns.profile
        rows[#rows+1]=row('Capture theme snapshot',T('Open'),function()
            local themes=R.field(db,'customThemes');if not B.plain(themes)then return say(nil,'theme storage unavailable')end
            local names={};for name,v in pairs(themes)do if B.id(name) and B.plain(v)then names[#names+1]=name end end;table.sort(names)
            local choices={};for _,name in ipairs(names)do local source=name;choices[#choices+1]=row(source,T('Capture'),function()
                local snapshot=D.copy(R.field(themes,source));if not snapshot then return say(nil,'theme unavailable')end
                return U.objectiveName('Snapshot name','',function(newName)
                    return U.show('Confirm theme snapshot',{row(source,newName),row('Confirm capture',T('Save'),function()
                        if not rawequal(root,ns.root) or not rawequal(db,ns.db) or profile~=ns.profile or not D.equal(R.field(R.field(db,'customThemes'),source),snapshot) then return say(nil,'theme changed; reopen')end
                        local ok,e=N.changeLibrary('themeVersions',newName,{name=source,definition=snapshot},nil,'CONFIRM');if not ok then return say(nil,e)end;return U.themes(N,say,newName)
                    end),row('Cancel',T('Back'),function()return U.themes(N,say)end)})
                end,say)
            end)end;choices[#choices+1]=row('Cancel',T('Back'),function()return U.themes(N,say)end);return U.show('Choose custom theme',choices)
        end)
        for _,v in ipairs(versions)do local name=v.key;rows[#rows+1]=row(name,v.name,function()return U.themes(N,say,name)end)end
        return U.show('Theme history',rows)
    end
    local expected=B.fetch('themeVersions',key);if not B.plain(expected) then return say(nil,'unknown snapshot')end
    local root,db=ns.root,ns.db
    rows={row('Back',T('Open'),function()return U.themes(N,say)end),row('Restore as new theme',T('Review'),function()
        if not unchanged(root,db,'themeVersions',key,expected)then return say(nil,'snapshot changed; reopen')end
        local themes=R.field(db,'customThemes');if not B.plain(themes)then return say(nil,'theme storage unavailable')end
        local name;for i=1,32 do local candidate='Nexus-copy-'..i;if rawget(themes,candidate)==nil then name=candidate;break end end
        if not name then return say(nil,'copy names exhausted')end
        return U.show('Confirm theme copy',{row('New theme name',name),row('Confirm restore',T('Restore'),function()
            if not unchanged(root,db,'themeVersions',key,expected)then return say(nil,'snapshot changed; reopen')end
            local ok,e=N.restoreTheme(key,name,'CONFIRM');if not ok then return say(nil,e)end;return U.themes(N,say,key)
        end),row('Cancel',T('Back'),function()return U.themes(N,say,key)end)})
    end)}
    rows[#rows+1]=row('Remove theme snapshot',T('Review'),function()
        return U.show('Confirm snapshot removal',{row(key,T('Live themes are unchanged')),row('Confirm snapshot removal',T('Remove'),function()
            if not unchanged(root,db,'themeVersions',key,expected)then return say(nil,'snapshot changed; reopen')end
            local ok,e=N.changeLibrary('themeVersions',key,nil,expected,'CONFIRM');if not ok then return say(nil,e)end;return U.themes(N,say)
        end),row('Cancel',T('Back'),function()return U.themes(N,say,key)end)})
    end)
    for _,v in ipairs(versions)do if v.key~=key then local other=v.key;rows[#rows+1]=row('Compare with',other,function()return N.command('theme compare '..key..' '..other)end)end end
    return U.show(T('Theme snapshot: ')..key,rows)
end

function U.publishDraft(N,say,key,name)
    local Q=ns.nexusProgress;local v,e=Q.preview(N,key,name);if not v then return say(nil,e) end
    local rows={row('New profile',v.name),row('Original profile',v.active)}
    for _,d in ipairs(v.rows) do rows[#rows+1]=row(d.key,tostring(d.before)..' -> '..tostring(d.after)) end
    rows[#rows+1]=row('Confirm create profile',T('Create'),function() local ok,err=Q.publish(N,key,name,'CONFIRM',v.token);if not ok then return say(nil,err) end;return U.show('Profile created',{row(v.name,T('Inactive; select in Profiles')),row('Original profile',v.active)}) end)
    rows[#rows+1]=row('Cancel',T('Back'),function()Q.cancel();return U.drafts(N,say,key)end)
    return U.show('Review independent profile',rows)
end

-- Read-only profession discovery; explicit import into the existing recipe planner.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,H,B=ns.nextRuntime,ns.roadmap,ns.nexusStorage
local Q={};ns.nexusRecipes=Q
local function api()
    if R.inCombat() then return nil,'outside combat only' end
    local t=C_TradeSkillUI
    if not R.readable(t) or type(t)~='table' or type(R.field(t,'GetRecipeInfo'))~='function' or type(R.field(t,'GetRecipeSchematic'))~='function' or R.ask(R.field(t,'IsTradeSkillReady'))~=true then return nil,'profession API unavailable or window not ready' end
    for _,k in ipairs({'IsTradeSkillLinked','IsTradeSkillGuild','IsNPCCrafting'}) do
        local fn=R.field(t,k);if type(fn)=='function' and R.ask(fn)~=false then return nil,'personal profession required' end
    end
    return t
end
local function read(t,id)
    local i=R.ask(R.field(t,'GetRecipeInfo'),id)
    if not B.plain(i) or R.field(i,'learned')~=true then return nil,'recipe not confirmed learned' end
    local s=R.ask(R.field(t,'GetRecipeSchematic'),id,false)
    if not B.plain(s) then return nil,'schematic unavailable' end
    local item=H.id(R.field(s,'outputItemID'));local lo=H.id(R.field(s,'quantityMin'));local hi=H.id(R.field(s,'quantityMax'))
    local slots=R.field(s,'reagentSlotSchematics')
    if not item or not lo or not hi or hi<lo or not B.array(slots,32) or #slots==0 then return nil,'unsupported output or slots' end
    local totals={};local inputs={}
    for _,slot in ipairs(slots) do
        if not B.plain(slot) then return nil,'invalid slot' end
        local rt,required=rawget(slot,'reagentType'),rawget(slot,'required')
        if not R.readable(rt) or not R.readable(required) then return nil,'restricted slot' end
        -- Only basic mandatory slots with exactly one item choice are representable.
        if rt~=1 or (required~=nil and required~=true) then return nil,'optional or special reagent slot' end
        local choices=R.field(slot,'reagents');local qty=H.id(R.field(slot,'quantityRequired'))
        if not qty or not B.array(choices,1) or #choices~=1 or not B.plain(choices[1]) then return nil,'ambiguous reagent' end
        local k=H.id(R.field(choices[1],'itemID'));if not k or k==item then return nil,'unsupported reagent' end
        local total=(totals[k] or 0)+qty;if not H.id(total) then return nil,'reagent overflow' end;totals[k]=total
    end
    for k,v in pairs(totals) do inputs[#inputs+1]={item=k,qty=v} end;table.sort(inputs,function(a,b)return a.item<b.item end)
    return {recipe=id,item=item,output=lo,maxOutput=hi,inputs=inputs,name=H.str(R.field(i,'name'),160) or tostring(id)}
end
local imports=setmetatable({}, {__mode='k'})
local function issue(v)
    if v then imports[v]={take=B.newConfirmation(),snapshot=ns.integrationData.copy(v)} end
    return v
end
function Q.cancelImport(v) if B.plain(v) then imports[v]=nil end end
function Q.preview(id)
    if not H.id(id) then return nil,'invalid recipe ID' end
    local t,e=api();if not t then return nil,e end;local v,err=read(t,id);if not v then return nil,err end;return issue(v)
end
function Q.scan(offset)
    offset=offset or 1;if not H.id(offset) or offset>10000 then return nil,'invalid offset' end
    local t,e=api();if not t then return nil,e end
    local ids=R.ask(R.field(t,'GetAllRecipeIDs'));if not B.array(ids,10000) then return nil,'recipe list unavailable' end
    local out={rows={},rejected=0,total=#ids,offset=offset};local stop=math.min(#ids,offset+39)
    for j=offset,stop do local id=H.id(ids[j]);local v=id and read(t,id);if v then out.rows[#out.rows+1]=issue(v) else out.rejected=out.rejected+1 end end
    if stop<#ids then out.next=stop+1 end;return out
end
function Q.import(id,expected,confirm)
    if confirm==nil then return nil,'confirmation required' end
    local p=B.plain(expected) and imports[expected];if not p then return nil,'current import preview required' end
    imports[expected]=nil
    if not p.take() or confirm~='CONFIRM' or not ns.integrationData.equal(expected,p.snapshot) then return nil,'confirmation cancelled, changed or expired' end
    if not H.id(id) or id~=p.snapshot.recipe then return nil,'recipe ID changed; preview again' end
    local t0,e=api();if not t0 then return nil,e end;local v,err=read(t0,id);if not v then return nil,err end
    if not ns.integrationData.equal(v,p.snapshot) then return nil,'recipe changed; preview again' end
    local t=B.section('recipes',false);local old=t and rawget(t,tostring(v.item));if not R.readable(old) or old~=nil then return nil,'output already has a recipe; existing definition preserved' end
    return ns.nexusWorkbench.saveRecipe(v.item,v.output,v.inputs)
end

-- Explicit replacement is separate from import: the default never overwrites.
local pendingReplacement
function Q.cancelReplacement() pendingReplacement=nil end
function Q.replacementPreview(id)
    pendingReplacement=nil
    local v,e=Q.preview(id);if not v then return nil,e end
    local t=B.section('recipes',false);local key=tostring(v.item)
    local raw=t and rawget(t,key)
    if not B.plain(raw) then return nil,'existing readable recipe required' end
    local old=B.fetch('recipes',key)
    if not B.plain(old) or not H.id(old.output) or not B.array(old.inputs,32) or #old.inputs==0 then return nil,'existing recipe malformed' end
    for _,r in ipairs(old.inputs) do if not B.plain(r) or not H.id(r.item) or not H.id(r.qty) then return nil,'existing recipe malformed' end end
    if not ns.integrationData.equal(raw,old) then return nil,'existing recipe restricted or malformed' end
    local ok,err=ns.nexusWorkbench.validateRecipe(v.item,v.output,v.inputs);if not ok then return nil,err end
    local proposed={output=v.output,inputs=v.inputs}
    if ns.integrationData.equal(old,proposed) then return nil,'recipe already matches' end
    local snapshot,err=ns.fantasy15.clean(v);if err then return nil,err end -- luacheck: ignore 411
    pendingReplacement={take=B.newConfirmation(),context=B.captureOwner(),root=ns.root,owner=t,key=key,old=old,recipe=snapshot,token={}}
    return {old=B.fetch('recipes',key),recipe=v,token=pendingReplacement.token}
end
function Q.replace(token,confirm)
    local p=pendingReplacement
    if not p or not rawequal(token,p.token) then return nil,'replacement preview required' end
    pendingReplacement=nil
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    local t=B.section('recipes',false)
    if not B.sameOwner(p.context) or not rawequal(t,p.owner) or not ns.integrationData.equal(rawget(t,p.key),p.old) then return nil,'saved recipe changed; preview again' end
    local v,e=Q.preview(p.recipe.recipe);if not v then return nil,e end
    if not ns.integrationData.equal(v,p.recipe) then return nil,'profession recipe changed; preview again' end
    return ns.nexusWorkbench.saveRecipe(v.item,v.output,v.inputs)
end

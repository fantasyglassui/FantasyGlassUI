-- Shared owned graphical renderer; no frames or timers at load.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,B=ns.nextRuntime,ns.nexusStorage
local V={};ns.nexusView=V
local canvas, tiles
local generation=0
local returnAction, owner
function V.guard(frame,fn)
    if type(fn)~='function' then return nil end
    local current, context=generation, owner
    return function(...)
        if current==generation and B.sameOwner(context) and R.frameWritable(frame) then return fn(...) end
    end
end
function V.hide()
    if canvas and R.frameWritable(canvas,true) then canvas:Hide();return true end
end
function V.render(title,items,colors,header,back)
    if R.inCombat() or not UIParent then return nil,'preview unavailable' end
    if not B.array(items,100) or type(title)~='string' then return nil,'invalid preview' end
    for _,v in ipairs(items) do
        if not B.plain(v) or not B.number(v.x,0,1) or not B.number(v.y,0,1) or not B.number(v.w,.001,1) or not B.number(v.h,.001,1) or v.x+v.w>1.000001 or v.y+v.h>1.000001 or (v.intensity~=nil and not B.number(v.intensity,0,1)) or (v.click~=nil and type(v.click)~='function') then return nil,'invalid preview geometry' end
    end
    local function validColors(colors)
        if not B.plain(colors) or not B.array(colors.fg,3) or not B.array(colors.bg,3) or #colors.fg~=3 or #colors.bg~=3 then return false end
        for i=1,3 do if not B.number(colors.fg[i],0,1) or not B.number(colors.bg[i],0,1) then return false end end;return true
    end
    if (colors and not validColors(colors)) or (header and not validColors(header)) then return nil,'invalid preview colors' end
    if not canvas then
        canvas=CreateFrame('Frame','FantasyGlassUINexusPreview',UIParent,ns.template);canvas:Hide();canvas:SetSize(540,390);canvas:SetPoint('CENTER');canvas:SetFrameStrata('DIALOG');canvas:SetBackdrop(ns.BACKDROP);ns:Paint(canvas,'SetBackdropColor','window',.97);ns:Paint(canvas,'SetBackdropBorderColor','@border',1);canvas:SetClampedToScreen(true)
        canvas.title=ns:NewText(canvas,14,'LEFT');canvas.title:SetPoint('TOPLEFT',12,-12);canvas.title:SetPoint('TOPRIGHT',canvas,'TOPRIGHT',-120,-12)
        canvas.header=canvas:CreateTexture(nil,'ARTWORK');canvas.header:SetPoint('TOPLEFT',8,-6);canvas.header:SetPoint('TOPRIGHT',-36,-6);canvas.header:SetHeight(28);canvas.header:Hide()
        local close=ns:CreateButton(canvas,'X',24,22,function() if R.frameWritable(canvas) then canvas:Hide() end end);close:SetPoint('TOPRIGHT',-8,-8)
        canvas.back=ns:CreateButton(canvas,ns:Tr('Back'),78,22,function() if returnAction then return returnAction() end end);canvas.back:SetPoint('TOPRIGHT',-36,-8);canvas.back:Hide()
        if type(UISpecialFrames)=='table' and ns.GameInsert then ns.GameInsert(UISpecialFrames,'UISpecialFrames','FantasyGlassUINexusPreview') end
        canvas.plot=CreateFrame('Frame',nil,canvas);canvas.plot:SetSize(500,320);canvas.plot:SetPoint('BOTTOM',0,14)
        tiles={}
        canvas:SetScript('OnHide',function(self)
            generation=generation+1;returnAction=nil;owner=nil
            if R.frameWritable(self,true) then
                self:SetScript('OnUpdate',nil)
                for _,b in ipairs(tiles) do
                    if R.frameWritable(b,true) then b:SetScript('OnClick',nil);b:SetScript('OnDragStart',nil);b:SetScript('OnDragStop',nil);b:RegisterForDrag() end
                end
            end
        end)
    end
    if not R.frameWritable(canvas) then return nil,'preview unavailable' end
    for _,b in ipairs(tiles) do if not R.frameWritable(b) then return nil,'preview unavailable' end end
    generation=generation+1;owner=B.captureOwner();returnAction=V.guard(canvas,back)
    if returnAction then canvas.back:Show() else canvas.back:Hide() end
    local palette=header or colors
    if palette then
        canvas.header:SetColorTexture(palette.bg[1],palette.bg[2],palette.bg[3],1);canvas.header:Show();canvas.title:SetTextColor(palette.fg[1],palette.fg[2],palette.fg[3],1)
    else canvas.header:Hide();canvas.title:SetTextColor(1,1,1,1) end
    canvas:SetScript("OnUpdate",nil);canvas.title:SetText(ns:Tr(title));for i,b in ipairs(tiles) do b:SetScript("OnDragStart",nil);b:SetScript("OnDragStop",nil);b:SetScript("OnClick",nil);b:RegisterForDrag();if i>#items then b:Hide() end end
    for i,v in ipairs(items) do local b=tiles[i];if not b then b=CreateFrame('Button',nil,canvas.plot);b.fill=b:CreateTexture(nil,'BACKGROUND');b.fill:SetAllPoints();b.text=ns:NewText(b,10,'CENTER');b.text:SetAllPoints();tiles[i]=b end
        b:ClearAllPoints();b:SetPoint('TOPLEFT',canvas.plot,'TOPLEFT',v.x*500,-v.y*320);b:SetSize(v.w*500,v.h*320);if colors then b.fill:SetColorTexture(colors.bg[1],colors.bg[2],colors.bg[3],1);b.text:SetTextColor(colors.fg[1],colors.fg[2],colors.fg[3],1) else b.fill:SetColorTexture(.12,.46,.66,v.intensity or .7);b.text:SetTextColor(1,1,1,1) end;b.text:SetText(v.label or '');b:SetScript('OnClick',V.guard(b,v.click));if R.ask(R.field(b,'IsShown'),b)~=true then b:Show() end
    end;canvas:Show();return true,nil,canvas,tiles
end

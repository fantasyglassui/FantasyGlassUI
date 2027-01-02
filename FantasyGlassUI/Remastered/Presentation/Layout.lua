local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local L={}
F.layout=L
-- Relative to the centre pair. The reserved area is local to the companion HUD.
local forms={
    Centred={gap=76}, Exploration={gap=68,dx=-82,dy=22,right=272},
    Minimal={gap=32,slim=true}, Dungeon={gap=96,dy=35},
    Raid={gap=110,dy=82}, Healer={gap=64,dy=-36,partyInside=true},
    Tank={gap=164,dy=48}, Arena={gap=128,dy=14},
    ["Small Screen"]={gap=22,stack=true,slim=true}, Ultrawide={gap=352},
    ["Large Text"]={gap=92,big=true}, Streamer={gap=72,left=290,dx=116},
    Wide={gap=208}, Stacked={gap=76,stack=true}
}
L.forms=forms
function L.dimensions(v,form)
    form=form or forms[v.layout] or forms.Centred
    local big=v.font>=175 or form.big
    local span=big and 380 or form.slim and 288 or 320
    local height=(big or v.font>=150) and 100 or 80
    if v.frameWidth>0 then span=math.max(big and 380 or 288,v.frameWidth) end
    if v.frameHeight>0 then height=math.max(height,v.frameHeight) end
    if v.portraitSize==80 and (v.portraits or v.portraitSpace=="Reserve") then
        span=math.max(span,328)
        height=math.max(height,88)
    end
    return span,height
end
-- Reserve the same footprint for unreadable, absent and changing status lines.
function L.groupMetrics(v)
    local size=F.type.size("body",v)   -- (17.0 in Fantasy Glass UI: one type system)
    local line=math.max(20,size+5)
    local base=math.max(({Compact=42,Regular=48,Roomy=62})[v.groupSize] or 48,math.ceil(v.font*.32))
    return base,line,size
end
-- One geometry source for the live monitor, the editor and saved layouts.
function L.bar(v,width)
    local size,gap=v.barSize,v.barGap
    local wanted=v.barColumns>0 and v.barColumns or 12
    local cols=1
    for _,n in ipairs({12,6,4,3,2,1}) do
        if n<=wanted and n*(size+gap)-gap<=width then cols=n break end
    end
    local rows=12/cols
    local band=size+(v.actionDetails and 20 or 0)
    local step=band+gap
    local w=cols*(size+gap)-gap
    local x=v.barAlign=="Left" and 0 or v.barAlign=="Right" and width-w or (width-w)/2
    return {cols=cols,rows=rows,w=w,h=(rows-1)*step+band,x=x,step=step,stride=size+gap,
        size=size,wrapped=cols<wanted}
end
function L.slot(bar,i)
    return bar.x+(i-1)%bar.cols*bar.stride,math.floor((i-1)/bar.cols)*bar.step
end
function L.plan(v,w,h,n,opponents,baseOnly)
    local form=forms[v.layout] or forms.Centred
    local span,height=L.dimensions(v,form)
    local edge=v.edge or 12
    local top,bottom=edge+(v.reserveTop or 0),edge+(v.reserveBottom or 0)
    local left,right=math.max(edge,form.left or 0),math.max(edge,form.right or 0)
    local available=w-left-right
    local gap=v.pairGap>0 and v.pairGap or form.gap
    local stacked=form.stack or span*2+gap>available
    local width=stacked and span or span*2+gap
    local nominal=width
    local lx,ly,tx,ty=0,0,stacked and 0 or span+gap,stacked and height+10 or 0
    local adjusted=v.leadX~=0 or v.leadY~=0 or v.targetX~=0 or v.targetY~=0
    local minX,minY=0,0
    local fallback
    if adjusted and not baseOnly then
        lx,ly,tx,ty=v.leadX,v.leadY,tx+v.targetX,ty+v.targetY
        minX,minY=math.min(0,lx,tx),math.min(0,ly,ty)
        width=math.max(nominal,lx+span,tx+span)-minX
        if width>available then fallback="Outside safe width"
        elseif stacked and ty-ly<height+8 or not stacked and tx-lx<span+8 then fallback="Frames too close" end
        if fallback then
            local p,why=L.plan(v,w,h,n,opponents,true)
            if p then p.adjustment=fallback end
            return p,why
        end
        lx,ly,tx,ty=lx-minX,ly-minY,tx-minX,ty-minY
    end
    local base,line=L.groupMetrics(v)
    if n>0 and v.partySelf then n=n+1 end
    local row=base+(n>0 and v.groupDetail and line or 0)+(n>0 and v.partyPets and line or 0)
    local linkRow=base+(v.linkedCasts and line or 0)
    local nominalLead=stacked and 2*height+10 or height
    local lead=math.max(nominalLead-minY,ly+height,ty+height)
    local linkCount=({Off=0,All=3,Opponents=opponents and #opponents or 5})[v.links] or 1
    local castHeight=stacked and ((v.cast and 40 or 0)+(v.playerCast and 40 or 0))
        or ((v.cast or v.playerCast) and 40 or 0)
    local partyBlock=n*(row+8)
    local linkBlock=linkCount*(linkRow+8)
    local rows=stacked and partyBlock+linkBlock or math.max(partyBlock,linkBlock)
    local resourceY=lead+castHeight+2
    local buffY=resourceY+(v.resources and 26 or 0)
    local debuffY=buffY+(stacked and v.auraView=="Both" and 50 or 0)
    local below=debuffY+(v.auraView~="Off" and 50 or 0)-2
    local partyY=below+8
    local actionY=below+rows
    local bar=L.bar(v,width)
    local band=v.buttons and bar.h+14 or 0
    local total=actionY+band
    local reflow
    if v.buttons and h<total+top+bottom and v.barColumns~=0 then
        local alt=F.copy(v)
        alt.barColumns=0
        local compact=L.bar(alt,width)
        if compact.h<bar.h then
            bar,band,reflow=compact,compact.h+14,true
            total=actionY+band
        end
    end
    if available<width or h<total+top+bottom then
        if adjusted and not baseOnly then
            local p,why=L.plan(v,w,h,n,opponents,true)
            if p then p.adjustment="Outside safe height" end
            return p,why
        end
        return nil,"Companion area too small. Game frames retained."
    end
    local shift=v.barDock=="Above" and band or 0
    if shift>0 then actionY=0 end
    local dx,dy=form.dx or 0,form.dy or 0
    local ax,ay=(w-nominal)/2+minX,(h-nominalLead)/2+minY-shift
    if v.anchor=="Top" then ay=top
    elseif v.anchor=="Bottom" then ay=h-bottom-total
    elseif v.anchor=="Left" then ax=left
    elseif v.anchor=="Right" then ax=w-right-width end
    local px,py=ax+v.offsetX+dx,ay+v.offsetY+dy
    local x=math.min(w-width-right,math.max(left,px))
    local y=math.min(h-total-bottom,math.max(top,py))
    local out={x=x,y=y,w=width,h=total,span=span,height=height,row=row,lead=lead,
        baseX=ax+dx,baseY=ay+dy,dx=dx,dy=dy,clamped=x~=px or y~=py,stacked=stacked,
        px=lx,py=ly+shift,tx=tx,ty=ty+shift,bar=bar,reflow=reflow,
        castY=shift+lead+4+(stacked and v.playerCast and 40 or 0),playerY=shift+lead+4,
        partyX=(form.partyInside and not stacked and gap/2 or 0)-minX,partyY=shift+partyY,
        linkX=(stacked and 0 or span+gap)-minX,linkY=shift+partyY+(stacked and n*(row+8) or 0),
        opponents=opponents,baseRow=base,linkRow=linkRow,groupLine=line,partyCount=n,actionStep=bar.step,
        resourceY=shift+resourceY,buffY=shift+buffY,debuffY=shift+debuffY,actionY=actionY,linkRows=linkCount}
    out.playerCastX,out.targetCastX=out.px,out.tx
    L.pieces(out,v,w,h)
    return out
end
-- (17.0 in Fantasy Glass UI: one Move for everything) Each piece's own offset (partyDX/DY, linkDX/DY, castDX/DY,
-- barDX/DY; Move mode, Options/Move.lua) moves it from where the plan puts it. It never changes the block, its fit or
-- its fallbacks: a piece that would leave the screen is held at its edge instead.
local function hold(d,start,size,limit)
    if not F.finite(d) or d==0 then return 0 end
    return math.max(-start,math.min(limit-size-start,d))
end
function L.pieces(p,v,w,h)
    local x,y=p.x,p.y
    local partyH=math.max(0,p.partyCount*(p.row+8)-8)
    local linkH=math.max(0,p.linkRows*(p.linkRow+8)-8)
    local dx,dy=hold(v.partyDX,x+p.partyX,p.span,w),hold(v.partyDY,y+p.partyY,partyH,h)
    p.partyX,p.partyY=p.partyX+dx,p.partyY+dy
    dx,dy=hold(v.linkDX,x+p.linkX,p.span,w),hold(v.linkDY,y+p.linkY,linkH,h)
    p.linkX,p.linkY=p.linkX+dx,p.linkY+dy
    local cl,cr=math.min(p.px,p.tx),math.max(p.px,p.tx)+p.span
    local ct,cb=math.min(p.playerY,p.castY),math.max(p.playerY,p.castY)+36
    dx,dy=hold(v.castDX,x+cl,cr-cl,w),hold(v.castDY,y+ct,cb-ct,h)
    p.playerCastX,p.targetCastX,p.castY,p.playerY=p.px+dx,p.tx+dx,p.castY+dy,p.playerY+dy
    dx,dy=hold(v.barDX,x+p.bar.x,p.bar.w,w),hold(v.barDY,y+p.actionY+8,p.bar.h,h)
    p.bar.x,p.actionY=p.bar.x+dx,p.actionY+dy
    return p
end
L.hold=hold
-- (end one Move for everything)
function L.place(f,parent,x,y)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
end

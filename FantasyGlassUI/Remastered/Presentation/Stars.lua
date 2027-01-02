local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local U,L=F.ui,F.layout
local S={}
F.stars=S
-- The same twenty locations are used by the editor and the smaller panel motif.
local sites={{9,13},{28,19},{52,11},{69,17},{90,12},
    {14,38},{32,43},{47,34},{75,40},{86,34},
    {8,61},{27,57},{54,62},{68,56},{92,63},
    {13,82},{33,84},{48,79},{74,85},{87,81}}
function S.point(ch,w,h)
    local pair=sites[ch:byte()-64]
    return w*pair[1]/100,h*pair[2]/100
end
function S.trace(parent,pattern,s,ox,oy,w,h,editor)
    local pool=parent.starTrace
    if not pool and not pattern then return end
    if not pool then pool={nodes={},dots={}} parent.starTrace=pool end
    local key=pattern and (pattern.."/"..s.design.."/"..tostring(s.rich).."/"..ox.."/"..oy.."/"..w.."/"..h)
    if key and key==pool.key then return end
    pool.key=key
    local a,b,n=0,0,0
    for i=1,#(pattern or "") do
        local x,y=S.point(pattern:sub(i,i),w,h)
        x,y=x+ox,y+oy
        if i>1 then
            local steps=math.min(editor and 27 or 7,math.ceil(math.sqrt((x-a)^2+(y-b)^2)/(editor and 10 or 8)))
            for j=1,steps-1 do
                n=n+1
                local t=j/steps
                local dot=pool.dots[n] or U.rect(parent,0,0,2,2,s.accent,editor and "ARTWORK" or "BACKGROUND")
                pool.dots[n]=dot
                L.place(dot,parent,a+(x-a)*t-1,b+(y-b)*t-1)
                U.paint(dot,s.accent,editor and .82 or .34)
                dot:Show()
            end
        end
        if not editor then
            local star=pool.nodes[i] or parent:CreateTexture(nil,"BACKGROUND")
            pool.nodes[i]=star
            local size=i==1 and 23 or i%2==0 and 12 or 16
            star:SetSize(size,size)
            L.place(star,parent,x-size/2,y-size/2)
            star:SetTexture(F.style.root.."star")
            star:SetVertexColor(s.accent[1],s.accent[2],s.accent[3],s.rich and .72 or .48)
            star:Show()
        end
        a,b=x,y
    end
    for i=n+1,#pool.dots do pool.dots[i]:Hide() end
    for i=#(pattern or "")+1,#pool.nodes do pool.nodes[i]:Hide() end
end

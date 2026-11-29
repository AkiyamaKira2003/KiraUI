-- Execute the shared geometry function from the actual library.
local file = assert(io.open("KiraUI.lua", "r"))
local source = file:read("*a"); file:close()
local body = assert(source:match("(local function popupGeometry%b().-)\nlocal function decimalsFromStep"))
local env = setmetatable({clamp=function(v,lo,hi) return math.max(lo,math.min(hi,v)) end}, {__index=_G})
local geometry = assert(load(body .. "\nreturn popupGeometry", "popupGeometry", "t", env))()
local function verify(ax,ay,aw,ah,vw,vh,minWidth,desiredHeight)
    local x,y,w,h,above = geometry(ax,ay,aw,ah,vw,vh,minWidth,desiredHeight)
    assert(x>=0 and y>=0 and w>=0 and h>=0)
    assert(x+w<=vw and y+h<=vh and h<=desiredHeight)
    if above then assert(y+h<=ay) else assert(y>=ay+ah) end
    return x,y,w,h,above
end
local x,y,w,h,above=verify(120,40,240,36,1067,600,180,212)
assert(x==120 and y==82 and w==240 and h==212 and not above)
x,y,w,h,above=verify(710,520,240,36,1067,600,180,212)
assert(above and y+h==514)
x,y,w,h,above=verify(50,135,250,36,320,260,600,400)
assert(above and w==304 and h==121)
for _,vw in ipairs({320,600,1067,1920}) do
    for _,vh in ipairs({240,390,600,1080}) do
        for ay=8,vh-44,17 do
            for _,desired in ipairs({42,144,246,600}) do
                verify(vw-75,ay,70,36,vw,vh,180,desired)
            end
        end
    end
end
assert(select(2,source:gsub("bindMenuPlacement%(popup,", ""))==4)
print("PASS popup placement: all four menu families, flips, width caps, constrained scrolling")

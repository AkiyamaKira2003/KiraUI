local f = assert(io.open("KiraUI.lua", "r"))
local source = f:read("*a"); f:close()
local flags = assert(source:match("(local closeBehavior =.-showMinimizeButton = showMinimizeButton == true)"))
local function policy(config)
    return assert(load(flags .. "\nreturn showMinimizeButton", "policy", "t",
        setmetatable({config=config}, {__index=_G})))()
end
assert(policy({}) == false)
assert(policy({ShowCloseButton=false}) == true)
assert(policy({ShowLauncher=false}) == true)
assert(policy({CloseBehavior="destroy"}) == true)
assert(policy({ShowMinimizeButton=true}) == true)
assert(policy({ShowCloseButton=false, ShowMinimizeButton=false}) == false)

local layout = assert(source:match("(local headerButtonSpace = 12.-)\n    %-%- Body"))
local responsive = assert(source:match("(local function applyHeaderLayout%b().-)\n    %-%- Responsive system"))
local tuple = function(...) return {...} end
for _, close in ipairs({true,false}) do
    for _, minimize in ipairs({true,false}) do
        local env = setmetatable({
            showCloseButton=close, showMinimizeButton=minimize, minimizeButton={}, phasePill={},
            title={}, subtitle={}, subtitleText="Subtitle", config={}, host={AbsoluteSize={X=900}},
            window={_minimized=false}, UDim2={new=tuple,fromOffset=tuple}, Enum={Font={GothamBold=1}},
        }, {__index=_G})
        local run = assert(load(layout.."\n"..responsive.."\nreturn applyHeaderLayout", "layout","t",env))()
        for _, width in ipairs({320,560,680,900}) do
            env.host.AbsoluteSize.X=width; run()
            local reserved=12+(close and 38 or 0)+(minimize and 44 or 0)
            assert(env.phasePill.Position[2]==-reserved)
            local expected=20+reserved+(env.phasePill.Visible and 138 or 10)
            assert(env.title.Size[2]==-expected and env.subtitle.Size[2]==-expected)
        end
    end
end
local handlers = assert(source:match("(if showCloseButton then%s+window:_connect%(closeButton.MouseButton1Click,.-)\n    window:_connect%(host:GetPropertyChangedSignal"))
local function signal() return {} end
local host,launcher,window = {Visible=true},{Visible=false},{_launcherEnabled=true,_hidden=false,_closeBehavior="hide"}
local visibility = assert(source:match("(function window:SetVisible%b().-)\n    function window:GetToggleKey"))
function window:_connect(sig,fn) sig.fn=fn end
function window:_closeDropdown() end
function window:_applyResponsive() end
function window:Destroy() self.destroyed=true end
local closeButton, launcherButton = {MouseButton1Click=signal()}, launcher
launcherButton.MouseButton1Click=signal()
local env=setmetatable({window=window,host=host,launcherButton=launcherButton,closeButton=closeButton,
    showCloseButton=true,syncLauncherShadow=function() end,task={defer=function(fn) fn() end}}, {__index=_G})
assert(load(visibility.."\n"..handlers,"visibility","t",env))()
closeButton.MouseButton1Click.fn()
assert(not host.Visible and launcher.Visible and not window:IsVisible())
launcherButton.MouseButton1Click.fn()
assert(host.Visible and not launcher.Visible and window:IsVisible())
window._closeBehavior="destroy"
closeButton.MouseButton1Click.fn()
assert(window.destroyed)
print("PASS launcher header: defaults, legacy opt-in, layout, hide/restore and destroy")

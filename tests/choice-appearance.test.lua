local f = assert(io.open("KiraUI.lua", "r"))
local source = f:read("*a"); f:close()
local body = assert(source:match("(local function createChoiceRow%b().-)\n%-%- All portal menus"))
local function signal()
    local s = {}
    function s:Connect(fn) self.fn = fn end
    function s:Fire() self.fn() end
    return s
end
local function node(class, props, parent)
    props.ClassName = class
    props.Children = {}
    props.MouseEnter, props.MouseLeave = signal(), signal()
    if parent then parent.Children[props.Name or #parent.Children+1] = props end
    return props
end
local tuple = function(...) return {...} end
local theme = {Text="white", Surface2="surface", Accent="accent", AccentSoft="soft", Border="border"}
local env = setmetatable({
    new=node, corner=function() end, stroke=function() return {} end,
    UDim2={new=tuple,fromOffset=tuple,fromScale=tuple}, Vector2={new=tuple},
    Enum={Font={GothamMedium=1},TextXAlignment={Left=1},TextTruncate={AtEnd=1}},
}, {__index=_G})
local create = assert(load(body.."\nreturn createChoiceRow","choice","t",env))()
local parent = {Children={}}
local item, setSelected = create(parent, theme, "Gamma", 30, true, false)
local label, mark = item.Children.ChoiceLabel, item.Children.SelectionMark
assert(label.Text=="Gamma" and label.TextColor3=="white" and item.Size[4]==30)
assert(mark.Visible and mark.BackgroundTransparency==1 and not mark.Children.Checkmark.Visible)
setSelected(true)
assert(mark.Children.Checkmark.Visible and mark.BackgroundTransparency==0 and item.BackgroundTransparency==0.22)
item.MouseEnter:Fire()
assert(item.BackgroundTransparency==0.08 and label.Text=="Gamma")
item.MouseLeave:Fire()
assert(item.BackgroundTransparency==0.22)
setSelected(false)
assert(item.BackgroundTransparency==1 and not mark.Children.Checkmark.Visible)
item.MouseEnter:Fire()
assert(item.BackgroundTransparency==0.25)
item.MouseLeave:Fire()
assert(item.BackgroundTransparency==1)
local single, setSingle = create(parent, theme, "Delta", 30, false, false)
assert(not single.Children.SelectionMark.Visible)
setSingle(true)
assert(single.Children.SelectionMark.Visible and single.Children.SelectionMark.Children.Checkmark.Visible)
assert(select(2,source:gsub("createChoiceRow%(popup, theme,", ""))==5)
assert(not source:find("[x]", 1, true))
print("PASS choice renderer: compact rows, tick state, hover, single/multiple, four menu families")

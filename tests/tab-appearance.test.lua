-- Run from the repository root with Lua 5.4. Exercise the actual selection logic.
local file = assert(io.open('KiraUI.lua', 'r'))
local source = file:read('*a'); file:close()
local selection = assert(source:match('(function window:SelectTab%(tabOrName%).-)\n    %-%- Dragging'))
local theme = {AccentSoft='selected', Surface='surface', Text='text', MutedText='muted'}
local function tab(name, isImage)
    return {
        Name=name, Page={}, NavButton={}, NavIndicator={}, NavStroke={}, NavGradient={}, NavLabel={},
        NavIcon={IsA=function(_, class) return isImage and class=='ImageLabel' end},
        _relayout=function() end,
    }
end
local first, second = tab('Overview', true), tab('Settings', false)
local closes, layouts = 0, 0
local window = {Tabs={first,second}, _closeDropdown=function() closes=closes+1 end}
local env = setmetatable({window=window, theme=theme, task={defer=function(fn) layouts=layouts+1; fn() end}}, {__index=_G})
assert(load(selection, 'SelectTab', 't', env))()
local function check(active, inactive)
    assert(window._activeTab==active and active.Page.Visible and not inactive.Page.Visible)
    assert(active.NavIndicator.Visible and not inactive.NavIndicator.Visible)
    assert(active.NavStroke.Transparency==0.35 and inactive.NavStroke.Transparency==1)
    assert(active.NavGradient.Enabled and not inactive.NavGradient.Enabled)
    assert(active.NavButton.BackgroundColor3==theme.AccentSoft and inactive.NavButton.BackgroundColor3==theme.Surface)
    assert(active.NavLabel.TextColor3==theme.Text and inactive.NavLabel.TextColor3==theme.MutedText)
end
window:SelectTab(first); check(first, second)
assert(first.NavIcon.ImageColor3==theme.Text and second.NavIcon.TextColor3==theme.MutedText)
window:SelectTab('Settings'); check(second, first)
assert(second.NavIcon.TextColor3==theme.Text and first.NavIcon.ImageColor3==theme.MutedText)
window:SelectTab('missing'); check(second, first)
assert(closes==2 and layouts==2)
print('PASS tab appearance and selection')

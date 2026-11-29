--[[
    Kira UI
    Responsive Roblox UI library for tablet / desktop-style script hubs.

    Features:
      - Window dragging
      - Windows-like resizing from 4 edges + 4 corners
      - Responsive sidebar and 1/2-column masonry sections
      - Portal-based dropdowns (no clipping / ZIndex overlap bugs)
      - Slider, Toggle, Dropdown, MultiSelect, Segmented, PlotPicker, Input, NumberMap, Button, Label
      - Decoupled :OnChanged() state API
      - Named config profiles with save / overwrite / load / list UI
      - Rounded border / opt-in soft image shadow
      - Status + Phase pill
      - Toast notifications
      - RightShift (configurable) show/hide
      - Runtime keybind picker
      - Floating restore launcher when hidden
      - Draggable compact launcher button
      - Rounded shell with opt-in synced shadow layers
      - Optional close button / launcher behavior for script-specific flows
      - Mouse + touch support

    Example:
      local KiraUI = loadstring(game:HttpGet("RAW_GITHUB_URL"))()
      local Window = KiraUI:CreateWindow({...})
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local KiraUI = {}
KiraUI.__index = KiraUI
KiraUI.Version = "0.6.20"

-- Lucide image icons hosted as Roblox image assets.
-- These are ImageLabel/ImageButton assets, not font/Unicode glyphs.
-- Therefore a Roblox font cannot replace them with square "missing glyph" boxes.
--
-- You may pass:
--   "settings"                    -> named icon below
--   "rbxassetid://7734053495"    -> direct image
--   {Image="...", RectOffset=..., RectSize=...} -> sprite sheet icon
KiraUI.Icons = {
    ["layout-dashboard"] = "rbxassetid://7733970318",
    ["home"] = "rbxassetid://7733960981",
    ["package"] = "rbxassetid://7734021469",
    ["box"] = "rbxassetid://7733917120",
    ["sprout"] = "rbxassetid://7743872071",
    ["carrot"] = "rbxassetid://8997382987",
    ["drumstick"] = "rbxassetid://8997385789",
    ["coffee"] = "rbxassetid://7733752630",
    ["electricity"] = "rbxassetid://7733771628",
    ["navigation"] = "rbxassetid://7734020989",
    ["navigation-2"] = "rbxassetid://7734020942",
    ["settings"] = "rbxassetid://7734053495",
    ["settings-2"] = "rbxassetid://8997386997",
    ["tent"] = "rbxassetid://7734078943",
    ["axe"] = "rbxassetid://7733674079",
    ["flame"] = "rbxassetid://7733798747",
    ["gem"] = "rbxassetid://7733942651",
    ["coins"] = "rbxassetid://7743866529",

    ["chevron-down"] = "rbxassetid://7733717447",
    ["chevron-up"] = "rbxassetid://7733919605",
    ["chevron-left"] = "rbxassetid://7733717651",
    ["chevron-right"] = "rbxassetid://7733717755",

    ["x"] = "rbxassetid://7743878857",
    ["x-circle"] = "rbxassetid://7743878496",
    ["minus"] = "rbxassetid://7734000129",
    ["maximize-2"] = "rbxassetid://7733992901",
    ["minimize-2"] = "rbxassetid://7733997870",

    ["save"] = "rbxassetid://7734052335",
    ["folder-open"] = "rbxassetid://8997386062",
    ["play"] = "rbxassetid://7743871480",
    ["refresh-cw"] = "rbxassetid://7734051052",
    ["trash-2"] = "rbxassetid://7743873772",
    ["download"] = "rbxassetid://7733770755",
    ["upload"] = "rbxassetid://7743875428",

    ["check"] = "rbxassetid://7733715400",
    ["check-square"] = "rbxassetid://7733919526",
    ["square"] = "rbxassetid://7743872181",
    ["circle"] = "rbxassetid://7733919881",
    ["info"] = "rbxassetid://7733964719",
    ["alert-triangle"] = "rbxassetid://7733658504",
    ["lock"] = "rbxassetid://7733992528",
    ["unlock"] = "rbxassetid://7743875263",
    ["sliders"] = "rbxassetid://7734058803",
    ["shopping-bag"] = "rbxassetid://7734056747",
    ["wrench"] = "rbxassetid://7743878358",
}

KiraUI.Icons.overview = KiraUI.Icons["layout-dashboard"]
KiraUI.Icons.materials = KiraUI.Icons["package"]
KiraUI.Icons.tree = KiraUI.Icons["sprout"]
KiraUI.Icons.food = KiraUI.Icons["carrot"]
KiraUI.Icons.functions = KiraUI.Icons["electricity"]
KiraUI.Icons.teleport = KiraUI.Icons["navigation"]
KiraUI.Icons.craft = KiraUI.Icons["box"]

-- Dynamic dropdown provider: KiraUI.other_player_names(Players, LocalPlayer).
function KiraUI.other_player_names(players, localPlayer)
    local result = {}
    for _, player in ipairs(players:GetPlayers()) do
        if player ~= localPlayer then table.insert(result, player.Name) end
    end
    table.sort(result)
    if #result == 0 then table.insert(result, "Ur alone haha") end
    return result
end

local DEFAULT_SHADOW_IMAGE = "rbxassetid://1316045217"
local DEFAULT_SHADOW_SLICE = Rect.new(10, 10, 118, 118)

KiraUI.Theme = {
    -- Celestial Blue Night, inspired by KiraShop's layered blue glass.
    Background = Color3.fromRGB(10, 24, 43),
    Surface = Color3.fromRGB(15, 38, 62),
    Surface2 = Color3.fromRGB(21, 49, 75),
    Surface3 = Color3.fromRGB(31, 64, 92),
    Border = Color3.fromRGB(103, 166, 197),
    Accent = Color3.fromRGB(24, 108, 153),
    AccentSoft = Color3.fromRGB(36, 83, 117),
    Text = Color3.fromRGB(239, 250, 255),
    MutedText = Color3.fromRGB(178, 211, 230),
    Success = Color3.fromRGB(91, 218, 145),
    Warning = Color3.fromRGB(245, 188, 87),
    Danger = Color3.fromRGB(226, 83, 99),
    Shadow = Color3.fromRGB(0, 0, 0),
}

local function merge(base, override)
    local out = {}
    for key, value in pairs(base) do
        out[key] = value
    end
    for key, value in pairs(override or {}) do
        out[key] = value
    end
    return out
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local ok, err = xpcall(fn, debug.traceback, ...)
    if not ok then
        warn("[Kira UI callback]", err)
    end
end

local function new(className, props, parent)
    local instance = Instance.new(className)
    for key, value in pairs(props or {}) do
        instance[key] = value
    end
    instance.Parent = parent
    return instance
end

local function normalizeIconKey(value)
    return tostring(value or "")
        :lower()
        :gsub("_", "-")
        :gsub("%s+", "-")
end

function KiraUI.ResolveIcon(icon)
    if icon == nil or icon == false then
        return nil
    end

    if type(icon) == "string" then
        local raw = tostring(icon)

        if raw:match("^rbxassetid://")
            or raw:match("^rbxasset://")
            or raw:match("^https?://")
        then
            return { Image = raw }
        end

        local named = KiraUI.Icons[normalizeIconKey(raw)]
        return named and { Image = named } or nil
    end

    if type(icon) == "table" then
        local image =
            icon.Image
            or icon.Asset
            or icon.Id
            or icon[1]

        if type(image) == "string" then
            image =
                KiraUI.Icons[normalizeIconKey(image)]
                or image
        end

        if type(image) ~= "string" or image == "" then
            return nil
        end

        return {
            Image = image,
            RectOffset =
                icon.ImageRectOffset
                or icon.RectOffset
                or icon.Offset
                or icon[2],
            RectSize =
                icon.ImageRectSize
                or icon.RectSize
                or icon[3],
            Rotation = tonumber(icon.Rotation) or 0,
        }
    end

    return nil
end

local function setImageIcon(imageObject, icon)
    if not imageObject then
        return false
    end

    local spec = KiraUI.ResolveIcon(icon)
    if not spec then
        imageObject.Image = ""
        imageObject.ImageRectOffset = Vector2.zero
        imageObject.ImageRectSize = Vector2.zero
        imageObject.Rotation = 0
        return false
    end

    imageObject.Image = spec.Image
    imageObject.ImageRectOffset =
        typeof(spec.RectOffset) == "Vector2"
        and spec.RectOffset
        or Vector2.zero
    imageObject.ImageRectSize =
        typeof(spec.RectSize) == "Vector2"
        and spec.RectSize
        or Vector2.zero
    imageObject.Rotation = spec.Rotation or 0

    return true
end

local function createImageIcon(parent, icon, props)
    local spec = KiraUI.ResolveIcon(icon)
    if not spec then
        return nil
    end

    local finalProps = {
        Name = "Icon",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = spec.Image,
        ImageRectOffset =
            typeof(spec.RectOffset) == "Vector2"
            and spec.RectOffset
            or Vector2.zero,
        ImageRectSize =
            typeof(spec.RectSize) == "Vector2"
            and spec.RectSize
            or Vector2.zero,
        ImageColor3 = Color3.new(1, 1, 1),
        ScaleType = Enum.ScaleType.Fit,
        Rotation = spec.Rotation or 0,
    }

    for key, value in pairs(props or {}) do
        finalProps[key] = value
    end

    return new("ImageLabel", finalProps, parent)
end

function KiraUI:PreloadIcons(iconList)
    local temporary = {}

    for _, icon in ipairs(iconList or {}) do
        local spec = self.ResolveIcon(icon)

        if spec then
            local image = Instance.new("ImageLabel")
            image.BackgroundTransparency = 1
            image.Image = spec.Image
            temporary[#temporary + 1] = image
        end
    end

    if #temporary > 0 then
        pcall(function()
            ContentProvider:PreloadAsync(temporary)
        end)
    end

    for _, object in ipairs(temporary) do
        object:Destroy()
    end
end

local function corner(parent, radius)
    return new("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
    }, parent)
end

local function stroke(parent, color, transparency, thickness)
    return new("UIStroke", {
        Color = color,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
    }, parent)
end

-- Chrome outlines must follow the component perimeter, not its text glyphs.
local function outline(parent, color, transparency)
    local border = stroke(parent, color, transparency, 1)
    border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    return border
end

local function padding(parent, left, right, top, bottom)
    return new("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or left or 0),
        PaddingTop = UDim.new(0, top or left or 0),
        PaddingBottom = UDim.new(0, bottom or top or left or 0),
    }, parent)
end

local function clamp(value, minValue, maxValue)
    return math.max(minValue, math.min(maxValue, value))
end

-- Public MultiSelect values remain ordered arrays for existing callers.
-- Accept boolean dictionaries as input too, and retain a separate lookup
-- index; membership checks need never rebuild/scan the selection array.
local function normalizeSelectedValues(values)
    local out, seen, mapped = {}, {}, {}
    if type(values) ~= "table" then
        values = values == nil and {} or {values}
    end
    for _, value in ipairs(values) do
        local name = tostring(value or "")
        if name ~= "" and not seen[name] then
            seen[name] = true
            out[#out + 1] = name
        end
    end
    for name, enabled in pairs(values) do
        if type(name) == "string" and enabled == true and name ~= ""
            and not seen[name] then
            seen[name] = true
            mapped[#mapped + 1] = name
        end
    end
    table.sort(mapped)
    for _, name in ipairs(mapped) do
        out[#out + 1] = name
    end
    return out
end

local function selectedLookup(values)
    local lookup = {}
    for _, name in ipairs(values or {}) do
        lookup[name] = true
    end
    return lookup
end

local function copySelectedLookup(lookup)
    local copy = {}
    for name in pairs(lookup) do
        copy[name] = true
    end
    return copy
end

-- Shared menu row: semantic label stays intact; selection is drawn separately.
local function createChoiceRow(parent, theme, value, height, multi, selected)
    local item = new("TextButton", {
        Name = "Choice",
        BackgroundColor3 = theme.AccentSoft,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -4, 0, height),
        Font = Enum.Font.GothamMedium,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 911,
    }, parent)
    corner(item, 7)
    local label = new("TextLabel", {
        Name = "ChoiceLabel",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(multi and 29 or 9, 0),
        Size = UDim2.new(1, -36, 1, 0),
        Font = Enum.Font.GothamMedium,
        Text = tostring(value),
        TextSize = 12,
        TextColor3 = theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 912,
    }, item)
    local check = new("Frame", {
        Name = "SelectionMark",
        BackgroundColor3 = theme.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = multi and UDim2.new(0, 7, 0.5, 0) or UDim2.new(1, -23, 0.5, 0),
        Size = UDim2.fromOffset(15, 15),
        ZIndex = 912,
    }, item)
    corner(check, 4)
    local checkBorder = stroke(check, theme.Border, 0.15, 1)
    -- Two rounded strokes form a check without depending on font or image assets.
    local tick = new("Frame", {
        Name = "Checkmark", BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1), ZIndex = 913,
    }, check)
    local short = new("Frame", {
        BackgroundColor3 = theme.Text, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(5, 8),
        Size = UDim2.fromOffset(5, 2), Rotation = 45, ZIndex = 913,
    }, tick)
    corner(short, 1)
    local long = new("Frame", {
        BackgroundColor3 = theme.Text, BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(9, 7),
        Size = UDim2.fromOffset(8, 2), Rotation = -45, ZIndex = 913,
    }, tick)
    corner(long, 1)
    local active, hovered = selected == true, false
    local function paint()
        item.BackgroundColor3 = active and theme.AccentSoft or theme.Surface2
        item.BackgroundTransparency = active and (hovered and 0.08 or 0.22) or (hovered and 0.25 or 1)
        label.TextColor3 = theme.Text
        check.Visible = multi or active
        check.BackgroundTransparency = active and 0 or 1
        checkBorder.Transparency = active and 1 or 0.15
        tick.Visible = active
    end
    item.MouseEnter:Connect(function() hovered = true; paint() end)
    item.MouseLeave:Connect(function() hovered = false; paint() end)
    paint()
    return item, function(valueSelected) active = valueSelected == true; paint() end
end

-- All portal menus share one placement policy in portal-local pixels.
-- Prefer below, flip above when useful, then shrink the scroll viewport
-- rather than pushing a tall popup back across its own trigger.
local function popupGeometry(ax, ay, aw, ah, vw, vh, minWidth, desiredHeight)
    local margin = math.min(8, math.floor(math.min(vw, vh) / 4))
    local gap = 6
    local width = math.min(math.max(aw, minWidth), math.max(1, vw - 2 * margin))
    local x = clamp(ax, margin, vw - margin - width)
    local bottom = clamp(ay + ah + gap, margin, vh - margin)
    local top = clamp(ay - gap, margin, vh - margin)
    local below = math.max(0, vh - margin - bottom)
    local above = math.max(0, top - margin)
    local opensAbove = below < desiredHeight and (above >= desiredHeight or above > below)
    local available = opensAbove and above or below
    local height = math.min(desiredHeight, available)
    local y = opensAbove and top - height or bottom
    return math.floor(x), math.floor(y), math.floor(width), math.floor(height), opensAbove
end

local function decimalsFromStep(step)
    local text = tostring(step or 1)
    local decimals = text:match("%.(%d+)")
    return decimals and #decimals or 0
end

local function roundToStep(value, minValue, step)
    step = step or 1
    if step <= 0 then
        return value
    end
    local snapped = minValue + math.floor(((value - minValue) / step) + 0.5) * step
    local decimals = decimalsFromStep(step)
    local power = 10 ^ decimals
    return math.floor(snapped * power + 0.5) / power
end

local function formatNumber(value, step)
    local decimals = decimalsFromStep(step or 1)
    return string.format("%." .. tostring(decimals) .. "f", value)
end

local function normalizeKeyCode(value)
    if value == nil or value == false then
        return nil
    end

    if typeof(value) == "EnumItem" then
        local text = tostring(value)
        if text:match("^Enum%.KeyCode%.") then
            return value
        end
    end

    if type(value) == "string" then
        local name = value:gsub("^Enum%.KeyCode%.", "")
        local ok, keyCode = pcall(function()
            return Enum.KeyCode[name]
        end)
        if ok and keyCode then
            return keyCode
        end
    end

    return nil
end

local function formatKeyCode(keyCode)
    keyCode = normalizeKeyCode(keyCode)
    if not keyCode then
        return "None"
    end

    return keyCode.Name or tostring(keyCode):gsub("^Enum%.KeyCode%.", "")
end

local function trimText(value)
    return (tostring(value or ""):match("^%s*(.-)%s*$")) or ""
end

local function sanitizeConfigName(value)
    local text = trimText(value)
    text = text:gsub("[\\/:*?\"<>|%c]", "_")
    text = text:gsub("^%.+", "")
    text = text:gsub("%s+", " ")
    text = trimText(text)

    if text == "" then
        text = "default"
    end

    return text
end

local function pathJoin(left, right)
    left = tostring(left or ""):gsub("\\", "/"):gsub("/+$", "")
    right = tostring(right or ""):gsub("\\", "/"):gsub("^/+", "")

    if left == "" then
        return right
    end

    if right == "" then
        return left
    end

    return left .. "/" .. right
end

local function fileApiAvailable()
    return type(writefile) == "function"
        and type(readfile) == "function"
end

local function ensureFolder(path)
    path = tostring(path or ""):gsub("\\", "/"):gsub("/+$", "")

    if path == "" then
        return true
    end

    if type(isfolder) == "function" then
        local okExisting, alreadyExists = pcall(isfolder, path)
        if okExisting and alreadyExists == true then
            return true
        end
    end

    if type(makefolder) ~= "function" then
        return false, "This executor cannot create folders."
    end

    local current = ""

    for part in path:gmatch("[^/]+") do
        current = current == "" and part or (current .. "/" .. part)

        local exists = false
        if type(isfolder) == "function" then
            local ok, result = pcall(isfolder, current)
            exists = ok and result == true
        end

        if not exists then
            local ok, err = pcall(makefolder, current)

            if not ok then
                if type(isfolder) == "function" then
                    local checkOk, result = pcall(isfolder, current)
                    if checkOk and result == true then
                        ok = true
                    end
                end

                if not ok then
                    return false, tostring(err)
                end
            end
        end
    end

    return true
end

local function encodeConfigValue(value, seen)
    local valueType = type(value)

    if valueType == "nil"
        or valueType == "boolean"
        or valueType == "number"
        or valueType == "string" then

        return value
    end

    if typeof(value) == "EnumItem" then
        return value.Name
    end

    if valueType ~= "table" then
        return nil
    end

    seen = seen or {}
    if seen[value] then
        return nil
    end
    seen[value] = true

    local out = {}

    for key, child in pairs(value) do
        local keyType = type(key)

        if keyType == "string" or keyType == "number" then
            local encoded = encodeConfigValue(child, seen)

            if encoded ~= nil then
                out[key] = encoded
            end
        end
    end

    seen[value] = nil
    return out
end

local function makeValueObject(defaultValue, callback)
    local object = {
        Value = defaultValue,
        _listeners = {},
        _callback = callback,
    }

    function object:OnChanged(fn)
        if type(fn) == "function" then
            table.insert(self._listeners, fn)
        end
        return self
    end

    function object:_emit(value)
        safeCall(self._callback, value)
        for _, fn in ipairs(self._listeners) do
            safeCall(fn, value)
        end
    end

    return object
end

local function resolveParent()
    local target = PlayerGui
    if type(gethui) == "function" then
        pcall(function()
            target = gethui()
        end)
    end
    return target
end

local function getViewport()
    local camera = workspace.CurrentCamera
    if camera then
        return camera.ViewportSize
    end
    return Vector2.new(1280, 720)
end

function KiraUI:CreateWindow(config)
    config = config or {}

    local theme = merge(self.Theme, config.Theme)
    local glass = clamp(tonumber(config.WindowTransparency) or 0.22, 0, 0.35)
    -- Extra depth must not make nested glass progressively opaque.
    local layerGlass = math.min(0.70, glass * 2.4)
    local popupGlass = clamp(tonumber(config.PopupTransparency) or 0.12, 0, 0.25)
    local startSize = config.Size or Vector2.new(900, 540)
    local minSize = config.MinSize or Vector2.new(560, 380)
    local maxSize = config.MaxSize or Vector2.new(1280, 850)
    local toggleKey
    if config.ToggleKey == nil then
        toggleKey = Enum.KeyCode.RightShift
    else
        toggleKey = normalizeKeyCode(config.ToggleKey)
    end
    local titleText = tostring(config.Title or "Kira UI")
    local subtitleText = tostring(config.Subtitle or "Responsive Roblox interface")
    local closeBehavior = string.lower(tostring(config.CloseBehavior or "hide"))
    local showCloseButton = config.ShowCloseButton ~= false
    local launcherEnabled = config.ShowLauncher ~= false
    -- The floating launcher replaces header-only minimization by default.
    -- Preserve the old affordance for windows without a hide-to-launcher path.
    local showMinimizeButton = config.ShowMinimizeButton
    if showMinimizeButton == nil then
        showMinimizeButton = not (showCloseButton and launcherEnabled and closeBehavior ~= "destroy")
    end
    showMinimizeButton = showMinimizeButton == true
    local launcherText = tostring(config.LauncherText or "K")
    local launcherIcon = config.LauncherIcon
    local launcherPosition = config.LauncherPosition or UDim2.new(0, 18, 0.5, 0)
    local launcherAnchorPoint = config.LauncherAnchorPoint or Vector2.new(0, 0.5)
    local launcherSize = config.LauncherSize or UDim2.fromOffset(46, 46)
    local launcherDraggable = config.LauncherDraggable ~= false
    local launcherColorA = config.LauncherColorA or theme.Surface3
    local launcherColorB = config.LauncherColorB or theme.AccentSoft
    local launcherRadius = tonumber(config.LauncherRadius) or 16
    local windowRadius = tonumber(config.WindowRadius) or 24
    local controlRadius = tonumber(config.ControlRadius) or 12
    local shadowEnabled = config.ShadowEnabled == true
    local shadowImage = tostring(config.ShadowImage or DEFAULT_SHADOW_IMAGE)
    local shadowOffset = config.ShadowOffset or Vector2.new(0, 10)
    local shadowSpread = tonumber(config.ShadowSpread) or 28
    local shadowTransparency = config.ShadowTransparency or 0.6
    local backdropEnabled = config.BackdropEnabled == true
    local backdropSpread = tonumber(config.BackdropSpread) or math.max(10, math.floor(shadowSpread * 0.45))
    local backdropTransparency = config.BackdropTransparency or 0.9
    local launcherShadowEnabled = config.LauncherShadowEnabled == true
    local launcherShadowOffset = config.LauncherShadowOffset or Vector2.new(0, 5)
    local launcherShadowSpread = tonumber(config.LauncherShadowSpread) or 14
    local launcherShadowTransparency = config.LauncherShadowTransparency or 0.68
    local configFolder =
        config.ConfigFolder
        or config.ConfigPath
        or pathJoin(
            "KiraUI/Configs",
            sanitizeConfigName(config.SingletonName or titleText)
        )
    local defaultConfigName =
        sanitizeConfigName(config.DefaultConfigName or "default")

    local uiParent = resolveParent()

    if config.SingletonName then
        local previous = uiParent:FindFirstChild(config.SingletonName)
        if previous then
            previous:Destroy()
        end
    end

    local gui = new("ScreenGui", {
        Name = config.SingletonName or ("KiraUI_" .. tostring(math.random(100000, 999999))),
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = config.DisplayOrder or 9999,
    }, uiParent)

    local window = {
        Gui = gui,
        Theme = theme,
        Tabs = {},
        _connections = {},
        _activeTab = nil,
        _openDropdown = nil,
        _keybindCapture = nil,
        _hidden = false,
        _minimized = false,
        _destroyed = false,
        _minSize = minSize,
        _maxSize = maxSize,
        _toggleKey = toggleKey,
        _toggleKeyListeners = {},
        _closeBehavior = closeBehavior,
        _showCloseButton = showCloseButton,
        _launcherEnabled = launcherEnabled,
        _savedSize = startSize,
        _configFolder = configFolder,
        _defaultConfigName = defaultConfigName,
        _configItems = {},
        _configItemList = {},
        _bridgeEnabled = config.BridgeEnabled == true,
        _bridgeNamespace = tostring(config.BridgeNamespace or config.SingletonName or titleText),
        _bridgeItems = {},
        _bridgeOrder = {},
    }

    function window:_connect(signal, fn)
        local connection = signal:Connect(fn)
        table.insert(self._connections, connection)
        return connection
    end

    function window:_closeDropdown()
        if self._openDropdown and self._openDropdown.Close then
            self._openDropdown:Close()
        end
        self._openDropdown = nil
    end

    function window:_getConfigFlag(options)
        options = options or {}
        return options.Flag
            or options.ConfigKey
            or options.SaveKey
    end

    -- Opt-in, local-only control registry for executor/Bridge commands.
    -- Only flagged controls are addressable; no arbitrary Lua evaluation,
    -- remote access, or privileged GUI instance is exposed by this API.
    function window:_registerBridgeControl(object, options)
        if not self._bridgeEnabled or type(object) ~= "table" then
            return object
        end
        options = options or {}
        local id = trimText(options.BridgeId or self:_getConfigFlag(options))
        if id == "" then return object end
        local kind = options.BridgeType
        if not kind then
            if type(object.Value) == "boolean" then
                kind = "toggle"
            elseif type(object.Value) == "number" then
                kind = "number"
            elseif type(object.Value) == "table" then
                kind = "multi"
            elseif type(object.Value) == "string" then
                kind = "text"
            elseif typeof(object.Value) == "EnumItem" then
                kind = "keybind"
            else
                return object
            end
        end
        if not self._bridgeItems[id] then
            table.insert(self._bridgeOrder, id)
        end
        self._bridgeItems[id] = {
            Id = id,
            Name = tostring(options.Text or options.Name or id),
            Kind = kind,
            Object = object,
            Writable = options.BridgeWritable ~= false
                and (kind ~= "button" or options.BridgeAction == true),
            Action = kind == "button" and options.BridgeAction == true and options.Callback or nil,
        }
        return object
    end

    function window:ListBridgeControls()
        if self._destroyed or not self._bridgeEnabled then return {} end
        local result = {}
        for _, id in ipairs(self._bridgeOrder) do
            local item = self._bridgeItems[id]
            if item then
                result[#result + 1] = {
                    id = id,
                    name = item.Name,
                    kind = item.Kind,
                    writable = item.Writable,
                    value = encodeConfigValue(item.Object.Value),
                }
            end
        end
        return result
    end

    function window:GetBridgeControl(id)
        if self._destroyed or not self._bridgeEnabled then
            return false, "Bridge not available"
        end
        local entry = self._bridgeItems[tostring(id)]
        if not entry then return false, "Unknown control" end
        return true, {
            id = entry.Id,
            name = entry.Name,
            kind = entry.Kind,
            writable = entry.Writable,
            value = encodeConfigValue(entry.Object.Value),
        }
    end

    function window:SetBridgeControl(id, value)
        if self._destroyed or not self._bridgeEnabled then
            return false, "Bridge not available"
        end
        local item = self._bridgeItems[tostring(id)]
        if not item then return false, "Unknown control" end
        if not item.Writable or item.Kind == "button" then
            return false, "Control is not writable"
        end
        if type(item.Object.SetValue) ~= "function" then
            return false, "Control has no SetValue API"
        end
        if item.Kind == "toggle" and type(value) ~= "boolean" then
            return false, "Toggle requires boolean"
        end
        if item.Kind == "number" and
            (type(value) ~= "number" or value ~= value or math.abs(value) == math.huge) then
            return false, "Numeric control requires finite number"
        end
        if item.Kind == "multi" and type(value) ~= "table" then
            return false, "MultiSelect requires an array or boolean map"
        end
        if item.Kind == "text" and type(value) ~= "string" then
            return false, "Text control requires string"
        end
        if item.Kind == "keybind" and type(value) ~= "string" then
            return false, "Keybind requires key name string"
        end
        local ok, message = pcall(item.Object.SetValue, item.Object, value, false)
        if not ok then return false, tostring(message) end
        return self:GetBridgeControl(id)
    end

    function window:InvokeBridgeControl(id)
        if self._destroyed or not self._bridgeEnabled then
            return false, "Bridge not available"
        end
        local item = self._bridgeItems[tostring(id)]
        if not item or not item.Writable
            or item.Kind ~= "button" or type(item.Action) ~= "function" then
            return false, "No explicitly exposed button action"
        end
        local ok, result = pcall(item.Action)
        if not ok then return false, tostring(result) end
        return true, encodeConfigValue(result)
    end

    function window:_maybeRegisterConfig(object, options)
        local flag = self:_getConfigFlag(options)

        self:_registerBridgeControl(object, options)

        if flag and options.Save ~= false then
            self:RegisterConfigItem(flag, object, options)
        end

        return object
    end

    function window:RegisterConfigItem(flag, object, itemOptions)
        flag = trimText(flag)

        if flag == "" or type(object) ~= "table" then
            return object
        end

        itemOptions = itemOptions or {}

        if not self._configItems[flag] then
            table.insert(self._configItemList, flag)
        end

        self._configItems[flag] = {
            Flag = flag,
            Object = object,
            Getter = itemOptions.Getter or itemOptions.Get,
            Setter = itemOptions.Setter or itemOptions.Set,
        }

        return object
    end

    function window:GetConfigValues()
        local values = {}

        for _, flag in ipairs(self._configItemList) do
            local item = self._configItems[flag]

            if item then
                local value = nil

                if type(item.Getter) == "function" then
                    local ok, result = pcall(item.Getter, item.Object)
                    if ok then
                        value = result
                    end
                elseif item.Object then
                    value = item.Object.Value
                end

                value = encodeConfigValue(value)

                if value ~= nil then
                    values[flag] = value
                end
            end
        end

        return values
    end

    function window:GetWindowLayout()
        local targetHost = self.Host

        if not targetHost then
            return nil
        end

        local normalSize =
            self._minimized
            and self._savedSize
            or Vector2.new(
                targetHost.Size.X.Offset,
                targetHost.Size.Y.Offset
            )

        if not normalSize then
            normalSize = self._savedSize
                or Vector2.new(
                    targetHost.AbsoluteSize.X,
                    targetHost.AbsoluteSize.Y
                )
        end

        return {
            X = targetHost.Position.X.Offset,
            Y = targetHost.Position.Y.Offset,
            Width = normalSize.X,
            Height = normalSize.Y,
        }
    end

    function window:ApplyWindowLayout(layout)
        if type(layout) ~= "table"
            or not self.Host
        then
            return false
        end

        local targetHost = self.Host
        local vp = getViewport()
        local margin = 8

        local width =
            tonumber(layout.Width)
            or tonumber(layout.W)
            or targetHost.Size.X.Offset

        local height =
            tonumber(layout.Height)
            or tonumber(layout.H)
            or targetHost.Size.Y.Offset

        local minWidth =
            math.min(
                self._minSize.X,
                math.max(240, vp.X - margin * 2)
            )

        local minHeight =
            math.min(
                self._minSize.Y,
                math.max(180, vp.Y - margin * 2)
            )

        local maxWidth =
            math.min(
                self._maxSize.X,
                math.max(minWidth, vp.X - margin * 2)
            )

        local maxHeight =
            math.min(
                self._maxSize.Y,
                math.max(minHeight, vp.Y - margin * 2)
            )

        width = clamp(width, minWidth, maxWidth)
        height = clamp(height, minHeight, maxHeight)

        local x =
            tonumber(layout.X)
            or targetHost.Position.X.Offset

        local y =
            tonumber(layout.Y)
            or targetHost.Position.Y.Offset

        x = clamp(
            x,
            margin,
            math.max(
                margin,
                vp.X - width - margin
            )
        )

        y = clamp(
            y,
            margin,
            math.max(
                margin,
                vp.Y - height - margin
            )
        )

        -- A config always remembers the NORMAL window size.
        -- If the UI is minimized while loading, update _savedSize and keep
        -- the 60px header compact; unminimizing restores the loaded size.
        self._savedSize =
            Vector2.new(width, height)

        targetHost.Position =
            UDim2.fromOffset(
                math.floor(x),
                math.floor(y)
            )

        if not self._minimized then
            targetHost.Size =
                UDim2.fromOffset(
                    math.floor(width),
                    math.floor(height)
                )
        end

        task.defer(function()
            if not self._destroyed then
                self:_applyResponsive()
            end
        end)

        return true
    end

    function window:ApplyConfig(values, options)
        if type(values) ~= "table" then
            return false, "Config data is invalid."
        end

        options = options or {}
        local applied = 0

        for _, flag in ipairs(self._configItemList) do
            local item = self._configItems[flag]
            local value = values[flag]

            if item and value ~= nil then
                local ok, err

                if type(item.Setter) == "function" then
                    ok, err = pcall(item.Setter, value, item.Object)
                elseif item.Object and type(item.Object.SetValue) == "function" then
                    ok, err = pcall(function()
                        item.Object:SetValue(value, options.Silent == true)
                    end)
                end

                if ok then
                    applied += 1
                elseif err then
                    warn(
                        "[Kira UI config] "
                            .. tostring(flag)
                            .. ": "
                            .. tostring(err)
                    )
                end
            end
        end

        return true, applied
    end

    function window:_configFilePath(name)
        local safeName = sanitizeConfigName(name or self._defaultConfigName)
        return pathJoin(self._configFolder, safeName .. ".json"), safeName
    end

    function window:_autoLoadFilePath()
        return pathJoin(self._configFolder, "_autoload.json")
    end

    function window:SaveConfig(name, options)
        if not fileApiAvailable() then
            return false, "This executor cannot save files."
        end

        options = options or {}

        local okFolder, folderError = ensureFolder(self._configFolder)
        if not okFolder then
            return false, folderError
        end

        local path, safeName = self:_configFilePath(name)
        local exists = false

        if type(isfile) == "function" then
            local okExists, result = pcall(isfile, path)
            exists = okExists and result == true
        end

        if exists and options.Overwrite == false then
            return false, "A config with this name already exists."
        end

        local payload = {
            Library = "KiraUI",
            Version = KiraUI.Version,
            Name = safeName,
            SavedAt = os.time(),
            Values = self:GetConfigValues(),

            -- Persist UI geometry with each named profile.
            -- Size always means the normal/unminimized window size.
            WindowLayout = self:GetWindowLayout(),
        }

        local okJson, json = pcall(function()
            return HttpService:JSONEncode(payload)
        end)

        if not okJson then
            return false, tostring(json)
        end

        local okWrite, writeError = pcall(writefile, path, json)
        if not okWrite then
            return false, tostring(writeError)
        end

        return true, safeName
    end

    function window:ReadConfig(name)
        if not fileApiAvailable() then
            return false, "This executor cannot read saved files."
        end

        local path, safeName = self:_configFilePath(name)

        if type(isfile) == "function" then
            local okExists, result = pcall(isfile, path)
            if okExists and result ~= true then
                return false, "Config not found: " .. safeName
            end
        end

        local okRead, source = pcall(readfile, path)
        if not okRead then
            return false, tostring(source)
        end

        local okJson, payload = pcall(function()
            return HttpService:JSONDecode(source)
        end)

        if not okJson or type(payload) ~= "table" then
            return false, "Config file is damaged or not JSON."
        end

        local values = payload.Values or payload
        if type(values) ~= "table" then
            return false, "Config file has no saved values."
        end

        return true, values, payload
    end

    function window:LoadConfig(name, options)
        local okRead, values, payload = self:ReadConfig(name)
        if not okRead then
            return false, values
        end

        local okApply, appliedOrError =
            self:ApplyConfig(values, options)

        if not okApply then
            return false, appliedOrError
        end

        -- Backward compatible: old profiles simply have no WindowLayout.
        if type(payload) == "table"
            and type(payload.WindowLayout) == "table"
        then
            self:ApplyWindowLayout(
                payload.WindowLayout
            )
        end

        return true, appliedOrError, payload
    end

    function window:SetAutoLoadConfig(name, options)
        if not fileApiAvailable() then
            return false, "This executor cannot save files."
        end

        options = options or {}

        local _, safeName = self:_configFilePath(name)

        if safeName == "_autoload" then
            return false, "This name is reserved."
        end

        if options.RequireExisting ~= false then
            local okRead, readError = self:ReadConfig(safeName)

            if not okRead then
                return false, readError
            end
        end

        local okFolder, folderError = ensureFolder(self._configFolder)
        if not okFolder then
            return false, folderError
        end

        local payload = {
            Library = "KiraUI",
            Version = KiraUI.Version,
            Name = safeName,
            SavedAt = os.time(),
        }

        local okJson, json = pcall(function()
            return HttpService:JSONEncode(payload)
        end)

        if not okJson then
            return false, tostring(json)
        end

        local okWrite, writeError =
            pcall(writefile, self:_autoLoadFilePath(), json)

        if not okWrite then
            return false, tostring(writeError)
        end

        return true, safeName
    end

    function window:GetAutoLoadConfig()
        if not fileApiAvailable() then
            return false, "This executor cannot read saved files."
        end

        local path = self:_autoLoadFilePath()

        if type(isfile) == "function" then
            local okExists, exists = pcall(isfile, path)
            if okExists and exists ~= true then
                return true, nil
            end
        end

        local okRead, source = pcall(readfile, path)
        if not okRead then
            return true, nil
        end

        local okJson, payload = pcall(function()
            return HttpService:JSONDecode(source)
        end)

        if not okJson or type(payload) ~= "table" then
            return false, "Autoload setting is damaged."
        end

        local rawName = trimText(payload.Name)
        if rawName == "" then
            return true, nil
        end

        local name = sanitizeConfigName(rawName)
        if name == "_autoload" then
            return true, nil
        end

        return true, name
    end

    function window:ClearAutoLoadConfig()
        if type(delfile) ~= "function" then
            return false, "This executor cannot delete config files."
        end

        local path = self:_autoLoadFilePath()

        if type(isfile) == "function" then
            local okExists, exists = pcall(isfile, path)
            if okExists and exists ~= true then
                return true, nil
            end
        end

        local okDelete, err = pcall(delfile, path)
        if not okDelete then
            return false, tostring(err)
        end

        return true, nil
    end

    function window:LoadAutoConfig(options)
        local okAuto, nameOrError = self:GetAutoLoadConfig()

        if not okAuto then
            return false, nameOrError
        end

        if not nameOrError then
            return true, nil, nil
        end

        local okLoad, appliedOrError =
            self:LoadConfig(nameOrError, options)

        if not okLoad then
            return false, appliedOrError, nameOrError
        end

        return true, appliedOrError, nameOrError
    end

    function window:ListConfigs()
        local okFolder = ensureFolder(self._configFolder)
        if not okFolder then
            return {}
        end

        if type(listfiles) ~= "function" then
            return {}
        end

        local okList, files = pcall(listfiles, self._configFolder)
        if not okList or type(files) ~= "table" then
            return {}
        end

        local names = {}

        for _, path in ipairs(files) do
            local fileName = tostring(path):gsub("\\", "/"):match("([^/]+)$")
            local configName = fileName and fileName:match("^(.*)%.json$")

            if configName
                and configName ~= ""
                and configName ~= "_autoload" then

                table.insert(names, configName)
            end
        end

        table.sort(names)
        return names
    end

    function window:DeleteConfig(name)
        if type(delfile) ~= "function" then
            return false, "This executor cannot delete config files."
        end

        local path, safeName = self:_configFilePath(name)

        if type(isfile) == "function" then
            local okExists, result = pcall(isfile, path)
            if okExists and result ~= true then
                return false, "Config not found: " .. safeName
            end
        end

        local okDelete, err = pcall(delfile, path)
        if not okDelete then
            return false, tostring(err)
        end

        local okAuto, autoName = self:GetAutoLoadConfig()
        if okAuto and autoName == safeName then
            self:ClearAutoLoadConfig()
        end

        return true, safeName
    end

    -- Full-screen portal used by dropdowns/toasts so section clipping can never cover them.
    local portal = new("Frame", {
        Name = "Portal",
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0, 0),
        ZIndex = 900,
        Active = false,
    }, gui)
    window.Portal = portal

    local function menuGeometry(anchor, minWidth, desiredHeight)
        local origin = portal.AbsolutePosition
        local size = portal.AbsoluteSize
        local position = anchor.AbsolutePosition - origin
        local anchorSize = anchor.AbsoluteSize
        return popupGeometry(
            position.X, position.Y, anchorSize.X, anchorSize.Y,
            size.X, size.Y, tonumber(minWidth) or 180, desiredHeight
        )
    end

    local function bindMenuPlacement(menu, anchor, minWidth, desiredHeight)
        local connections = {}
        local function update()
            if not menu.Parent or not anchor.Parent then return end
            local x, y, width, height = menuGeometry(anchor, minWidth, desiredHeight)
            menu.Position = UDim2.fromOffset(x, y)
            menu.Size = UDim2.fromOffset(width, height)
        end
        local function listen(instance, property)
            connections[#connections + 1] = instance:GetPropertyChangedSignal(property):Connect(update)
        end
        listen(anchor, "AbsolutePosition")
        listen(anchor, "AbsoluteSize")
        listen(portal, "AbsolutePosition")
        listen(portal, "AbsoluteSize")
        menu.Destroying:Once(function()
            for _, connection in ipairs(connections) do connection:Disconnect() end
        end)
        update()
    end

    local dismissLayer = new("TextButton", {
        Name = "DropdownDismiss",
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Visible = false,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 901,
    }, portal)
    window.DropdownDismiss = dismissLayer

    window:_connect(dismissLayer.MouseButton1Click, function()
        window:_closeDropdown()
    end)

    local launcherButton = new("TextButton", {
        Name = "RestoreLauncher",
        BackgroundColor3 = launcherColorA,
        BorderSizePixel = 0,
        AnchorPoint = launcherAnchorPoint,
        Position = launcherPosition,
        Size = launcherSize,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBlack,
        Text = launcherIcon and "" or launcherText,
        TextSize = config.LauncherTextSize or 24,
        TextColor3 = theme.Text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Visible = false,
        Active = true,
        ZIndex = 950,
    }, gui)
    corner(launcherButton, launcherRadius)
    stroke(launcherButton, theme.Text, 0.78, 1)

    local launcherIconLabel = createImageIcon(
        launcherButton,
        launcherIcon,
        {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.52, 0.52),
            ImageColor3 = theme.Text,
            ZIndex = 951,
        }
    )
    window.LauncherIcon = launcherIconLabel
    new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, launcherColorA),
            ColorSequenceKeypoint.new(1, launcherColorB),
        }),
        Rotation = 45,
    }, launcherButton)

    local launcherShadow = new("ImageLabel", {
        Name = "LauncherShadow",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = shadowImage,
        ImageColor3 = theme.Shadow,
        ImageTransparency = launcherShadowTransparency,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = DEFAULT_SHADOW_SLICE,
        AnchorPoint = Vector2.zero,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.fromOffset(0, 0),
        Visible = false,
        ZIndex = 949,
    }, gui)
    window.LauncherShadow = launcherShadow
    window.LauncherButton = launcherButton

    local function syncLauncherShadow()
        local visible = launcherShadowEnabled and launcherButton.Visible
        launcherShadow.Visible = visible
        if not visible then
            return
        end

        local size = launcherButton.AbsoluteSize
        local position = launcherButton.AbsolutePosition
        launcherShadow.Size = UDim2.fromOffset(
            math.max(0, size.X + launcherShadowSpread * 2),
            math.max(0, size.Y + launcherShadowSpread * 2)
        )
        launcherShadow.Position = UDim2.fromOffset(
            math.floor(position.X + launcherShadowOffset.X - launcherShadowSpread),
            math.floor(position.Y + launcherShadowOffset.Y - launcherShadowSpread)
        )
    end

    syncLauncherShadow()
    task.defer(syncLauncherShadow)

    window:_connect(launcherButton:GetPropertyChangedSignal("AbsolutePosition"), syncLauncherShadow)
    window:_connect(launcherButton:GetPropertyChangedSignal("AbsoluteSize"), syncLauncherShadow)

    do
        local draggingLauncher = false
        local launcherMoved = false
        local launcherDragStart = Vector2.zero

        local function setLauncherOffset(x, y)
            local vp = getViewport()
            local size = launcherButton.AbsoluteSize
            local margin = 8

            x = clamp(x, margin, math.max(margin, vp.X - size.X - margin))
            y = clamp(y, margin, math.max(margin, vp.Y - size.Y - margin))

            launcherButton.AnchorPoint = Vector2.new(0, 0)
            launcherButton.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
            syncLauncherShadow()
        end

        local function setLauncherCenter(position)
            local size = launcherButton.AbsoluteSize
            setLauncherOffset(position.X - (size.X / 2), position.Y - (size.Y / 2))
        end

        window:_connect(launcherButton.InputBegan, function(input)
            if not launcherDraggable then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                draggingLauncher = true
                launcherMoved = false
                launcherDragStart = input.Position
            end
        end)

        window:_connect(UserInputService.InputChanged, function(input)
            if not draggingLauncher then
                return
            end

            if input.UserInputType ~= Enum.UserInputType.MouseMovement
                and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            local delta = input.Position - launcherDragStart
            if math.abs(delta.X) > 3 or math.abs(delta.Y) > 3 then
                launcherMoved = true
            end

            if launcherMoved then
                setLauncherCenter(input.Position)
            end
        end)

        window:_connect(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                draggingLauncher = false
            end
        end)

        window._launcherWasDragged = function()
            local moved = launcherMoved
            launcherMoved = false
            return moved
        end

        window._clampLauncherToViewport = function()
            if launcherButton.Visible then
                setLauncherOffset(launcherButton.AbsolutePosition.X, launcherButton.AbsolutePosition.Y)
            else
                syncLauncherShadow()
            end
        end
    end

    local viewport = getViewport()
    local initialWidth = math.min(startSize.X, math.max(320, viewport.X - 24))
    local initialHeight = math.min(startSize.Y, math.max(260, viewport.Y - 24))
    local initialX = math.max(8, math.floor((viewport.X - initialWidth) / 2))
    local initialY = math.max(8, math.floor((viewport.Y - initialHeight) / 2))

    local host = new("Frame", {
        Name = "WindowHost",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(initialX, initialY),
        Size = UDim2.fromOffset(initialWidth, initialHeight),
        ZIndex = 10,
    }, gui)
    window.Host = host

    local sizeConstraint = new("UISizeConstraint", {}, host)
    window.SizeConstraint = sizeConstraint

    local function updateSizeConstraint()
        local vp = getViewport()
        sizeConstraint.MinSize = Vector2.new(
            math.min(minSize.X, math.max(240, vp.X - 16)),
            math.min(minSize.Y, math.max(180, vp.Y - 16))
        )
        sizeConstraint.MaxSize = Vector2.new(
            math.min(maxSize.X, math.max(sizeConstraint.MinSize.X, vp.X - 16)),
            math.min(maxSize.Y, math.max(sizeConstraint.MinSize.Y, vp.Y - 16))
        )
    end

    updateSizeConstraint()

    local backdropTotalSpread = shadowSpread + backdropSpread
    local backdrop = new("ImageLabel", {
        Name = "Backdrop",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = shadowImage,
        ImageColor3 = theme.Shadow,
        ImageTransparency = backdropTransparency,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = DEFAULT_SHADOW_SLICE,
        Position = UDim2.fromOffset(-backdropTotalSpread, -backdropTotalSpread),
        Size = UDim2.new(1, backdropTotalSpread * 2, 1, backdropTotalSpread * 2),
        Visible = shadowEnabled and backdropEnabled,
        ZIndex = 8,
    }, host)
    window.Backdrop = backdrop

    local shadow = new("ImageLabel", {
        Name = "DropShadow",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = shadowImage,
        ImageColor3 = theme.Shadow,
        ImageTransparency = shadowTransparency,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = DEFAULT_SHADOW_SLICE,
        Position = UDim2.fromOffset(shadowOffset.X - shadowSpread, shadowOffset.Y - shadowSpread),
        Size = UDim2.new(1, shadowSpread * 2, 1, shadowSpread * 2),
        Visible = shadowEnabled,
        ZIndex = 9,
    }, host)
    window.Shadow = shadow

    local main = new("Frame", {
        Name = "Main",
        BackgroundColor3 = theme.Background,
        BackgroundTransparency = glass,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,
        ZIndex = 11,
    }, host)
    corner(main, windowRadius)
    stroke(main, theme.Border:Lerp(theme.Text, 0.28), 0.32, 1)
    new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.new(0.94, 0.94, 0.96)),
        }),
        Rotation = 90,
    }, main)
    window.Main = main

    -- Header
    local header = new("Frame", {
        Name = "Header",
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = layerGlass,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 60),
        ZIndex = 12,
        Active = true,
    }, main)
    corner(header, windowRadius)
    new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.new(0.91, 0.93, 1)),
            ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
        }),
        Rotation = 12,
    }, header)

    local headerBottomFill = new("Frame", {
        Name = "HeaderBottomFill",
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = layerGlass,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, windowRadius),
        ZIndex = 12,
    }, header)

    -- Static chrome details never take input or affect the layout.
    local headerAccent = new("Frame", {
        Name = "HeaderAccent",
        BackgroundColor3 = theme.Accent:Lerp(theme.Text, 0.42),
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(9, 19),
        Size = UDim2.fromOffset(3, 22),
        ZIndex = 13,
    }, header)
    corner(headerAccent, 3)
    new("Frame", {
        Name = "HeaderDivider",
        BackgroundColor3 = theme.Border,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 13,
    }, header)

    local title = new("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(20, 8),
        Size = UDim2.new(1, -300, 0, 25),
        Font = Enum.Font.GothamBold,
        Text = titleText,
        TextSize = 19,
        TextColor3 = theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 13,
    }, header)

    local subtitle = new("TextLabel", {
        Name = "Subtitle",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(20, 33),
        Size = UDim2.new(1, -300, 0, 17),
        Font = Enum.Font.Gotham,
        Text = subtitleText,
        TextSize = 12,
        TextColor3 = theme.MutedText,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 13,
    }, header)

    local phasePill = new("TextLabel", {
        Name = "Phase",
        BackgroundColor3 = theme.Surface3,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -94, 0, 16),
        Size = UDim2.fromOffset(128, 29),
        Font = Enum.Font.GothamBold,
        Text = tostring(config.Phase or "IDLE"),
        TextSize = 10,
        TextColor3 = theme.Success,
        ZIndex = 14,
    }, header)
    corner(phasePill, controlRadius)
    outline(phasePill, theme.Border, 0.55)

    local minimizeButton = new("TextButton", {
        Name = "Minimize",
        BackgroundColor3 = theme.Surface3,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -50, 0, 15),
        Size = UDim2.fromOffset(34, 31),
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = "",
        TextSize = 16,
        TextColor3 = theme.Text,
        Visible = showMinimizeButton,
        Active = showMinimizeButton,
        ZIndex = 14,
    }, header)
    corner(minimizeButton, controlRadius)
    outline(minimizeButton, theme.Border, 0.65)

    local closeButton = new("TextButton", {
        Name = "Close",
        BackgroundColor3 = theme.Surface3,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 15),
        Size = UDim2.fromOffset(30, 31),
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = "",
        TextSize = 16,
        TextColor3 = theme.MutedText,
        Visible = showCloseButton,
        Active = showCloseButton,
        ZIndex = 14,
    }, header)
    corner(closeButton, controlRadius)
    outline(closeButton, theme.Border, 0.65)

    local minimizeIcon = createImageIcon(
        minimizeButton,
        "minus",
        {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(17, 17),
            ImageColor3 = theme.Text,
            ZIndex = 15,
        }
    )

    local closeIcon = createImageIcon(
        closeButton,
        "x",
        {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(16, 16),
            ImageColor3 = theme.MutedText,
            ZIndex = 15,
        }
    )

    window.MinimizeIcon = minimizeIcon
    window.CloseIcon = closeIcon

    window:_connect(minimizeButton.MouseEnter, function()
        TweenService:Create(
            minimizeButton,
            TweenInfo.new(0.12, Enum.EasingStyle.Quad),
            { BackgroundColor3 = theme.Surface2 }
        ):Play()
    end)
    window:_connect(minimizeButton.MouseLeave, function()
        TweenService:Create(
            minimizeButton,
            TweenInfo.new(0.12, Enum.EasingStyle.Quad),
            { BackgroundColor3 = theme.Surface3 }
        ):Play()
    end)
    window:_connect(closeButton.MouseEnter, function()
        if showCloseButton then
            TweenService:Create(
                closeButton,
                TweenInfo.new(0.12, Enum.EasingStyle.Quad),
                { BackgroundColor3 = theme.Danger }
            ):Play()
            if closeIcon then
                closeIcon.ImageColor3 = theme.Text
            end
        end
    end)
    window:_connect(closeButton.MouseLeave, function()
        if showCloseButton then
            TweenService:Create(
                closeButton,
                TweenInfo.new(0.12, Enum.EasingStyle.Quad),
                { BackgroundColor3 = theme.Surface3 }
            ):Play()
            if closeIcon then
                closeIcon.ImageColor3 = theme.MutedText
            end
        end
    end)

    local headerButtonSpace = 12
    if showCloseButton then
        headerButtonSpace = headerButtonSpace + 38
    end
    if showMinimizeButton then
        minimizeButton.Position = UDim2.new(1, -headerButtonSpace, 0, 15)
        headerButtonSpace = headerButtonSpace + 44
    end
    phasePill.Position = UDim2.new(1, -headerButtonSpace, 0, 16)

    -- Body
    local body = new("Frame", {
        Name = "Body",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 60),
        Size = UDim2.new(1, 0, 1, -98),
        ZIndex = 12,
    }, main)
    window.Body = body

    local sidebar = new("Frame", {
        Name = "Sidebar",
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = layerGlass,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(0, 180, 1, 0),
        ZIndex = 12,
    }, body)
    window.Sidebar = sidebar
    new("Frame", {
        Name = "SidebarDivider",
        BackgroundColor3 = theme.Border,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -1, 0, 0),
        Size = UDim2.new(0, 1, 1, 0),
        ZIndex = 13,
    }, sidebar)

    -- Sidebar tabs must remain reachable even when the window is very short.
    local nav = new("ScrollingFrame", {
        Name = "Navigation",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(10, 12),
        Size = UDim2.new(1, -20, 1, -24),
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = theme.Border,
        ScrollBarImageTransparency = 0.18,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        ClipsDescendants = true,
        ZIndex = 13,
    }, sidebar)

    local navLayout = new("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, nav)

    local function updateNavCanvas()
        if not nav.Parent then return end

        nav.CanvasSize = UDim2.fromOffset(
            0,
            math.max(0, navLayout.AbsoluteContentSize.Y + 2)
        )
    end

    window:_connect(
        navLayout:GetPropertyChangedSignal("AbsoluteContentSize"),
        updateNavCanvas
    )

    window:_connect(
        nav:GetPropertyChangedSignal("AbsoluteSize"),
        updateNavCanvas
    )

    task.defer(updateNavCanvas)

    local content = new("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(180, 0),
        Size = UDim2.new(1, -180, 1, 0),
        ZIndex = 12,
    }, body)
    window.Content = content

    -- Status
    local statusBar = new("Frame", {
        Name = "StatusBar",
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = layerGlass,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 38),
        ZIndex = 12,
    }, main)
    corner(statusBar, windowRadius)
    window.StatusBar = statusBar

    local statusTopFill = new("Frame", {
        Name = "StatusTopFill",
        BackgroundColor3 = theme.Surface,
        BackgroundTransparency = layerGlass,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, windowRadius),
        ZIndex = 12,
    }, statusBar)

    new("Frame", {
        Name = "StatusDivider",
        BackgroundColor3 = theme.Border,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = 13,
    }, statusBar)

    local statusDot = new("Frame", {
        Name = "Dot",
        BackgroundColor3 = theme.Success,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 15),
        Size = UDim2.fromOffset(8, 8),
        ZIndex = 13,
    }, statusBar)
    corner(statusDot, 20)

    local statusText = new("TextLabel", {
        Name = "Status",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(33, 0),
        Size = UDim2.new(1, -46, 1, 0),
        Font = Enum.Font.Gotham,
        Text = tostring(config.Status or "Kira UI ready"),
        TextSize = 11,
        TextColor3 = theme.MutedText,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 13,
    }, statusBar)
    window.StatusText = statusText
    window.PhaseText = phasePill
    window.TitleText = title
    window.SubtitleText = subtitle
    window.StatusDot = statusDot

    local notificationContainer = new("Frame", {
        Name = "Notifications",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.fromOffset(348, 440),
        ZIndex = 200,
    }, gui)
    window.Notifications = notificationContainer

    new("UIListLayout", {
        Padding = UDim.new(0, 10),
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
    }, notificationContainer)

    local notificationSerial = 0

    local function toneAccent(tone)
        if tone == "danger" or tone == "error" then
            return theme.Danger
        elseif tone == "warning" then
            return theme.Warning
        elseif tone == "success" then
            return theme.Success
        end

        return theme.Accent
    end

    function window:Notify(options)
        if type(options) ~= "table" then
            options = {
                Text = tostring(options or ""),
            }
        end

        notificationSerial += 1

        local titleValue =
            tostring(
                options.Title
                or options.Name
                or "Kira Hub"
            )
        local messageValue =
            tostring(
                options.Text
                or options.Message
                or ""
            )
        local duration =
            math.max(
                0.8,
                tonumber(
                    options.Duration
                )
                or 3
            )
        local toastWidth =
            math.max(
                286,
                tonumber(
                    options.Width
                )
                or 338
            )
        local accentColor =
            toneAccent(
                options.Tone
            )

        local textLeft = 60
        local textRight = 42
        local contentWidth =
            math.max(
                160,
                toastWidth
                - textLeft
                - textRight
            )
        local messageBounds =
            TextService:GetTextSize(
                messageValue,
                11,
                Enum.Font.Gotham,
                Vector2.new(
                    contentWidth,
                    1000
                )
            )
        local messageHeight =
            messageValue ~= ""
            and math.max(
                16,
                math.ceil(
                    messageBounds.Y
                )
            )
            or 0
        local naturalHeight =
            messageValue ~= ""
            and math.max(
                82,
                52 + messageHeight
            )
            or 62
        local height =
            math.max(
                58,
                tonumber(
                    options.Height
                )
                or naturalHeight
            )

        local card = new("Frame", {
            Name = "Toast",
            BackgroundColor3 = theme.Surface2,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            LayoutOrder = notificationSerial,
            Size = UDim2.fromOffset(
                toastWidth,
                0
            ),
            ClipsDescendants = true,
            ZIndex = 201,
        }, notificationContainer)

        corner(card, 12)
        stroke(
            card,
            theme.Border,
            0.34,
            1
        )

        -- Important: this rail is intentionally inset.
        -- Roblox UICorner does not geometrically clip children, so a full-height
        -- edge rail visually cuts through the rounded border. Keeping it inside
        -- the card produces a much cleaner professional toast.
        local accent = new("Frame", {
            Name = "Accent",
            BackgroundColor3 = accentColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(
                8,
                11
            ),
            Size = UDim2.new(
                0,
                3,
                1,
                -22
            ),
            ZIndex = 202,
        }, card)
        corner(accent, 4)

        local iconTile = new("Frame", {
            Name = "ToneTile",
            BackgroundColor3 = accentColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(
                20,
                14
            ),
            Size = UDim2.fromOffset(
                30,
                30
            ),
            ZIndex = 202,
        }, card)
        corner(iconTile, 9)

        local dot = new("Frame", {
            Name = "ToneDot",
            BackgroundColor3 = accentColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(
                0.5,
                0.5
            ),
            Position = UDim2.fromScale(
                0.5,
                0.5
            ),
            Size = UDim2.fromOffset(
                8,
                8
            ),
            ZIndex = 203,
        }, iconTile)
        corner(dot, 20)

        local toastTitle = new("TextLabel", {
            Name = "Title",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(
                textLeft,
                12
            ),
            Size = UDim2.new(
                1,
                -textLeft
                    - 34,
                0,
                19
            ),
            Font = Enum.Font.GothamSemibold,
            Text = titleValue,
            TextSize = 12,
            TextColor3 = theme.Text,
            TextTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 203,
        }, card)

        local toastText = new("TextLabel", {
            Name = "Text",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(
                textLeft,
                35
            ),
            Size = UDim2.new(
                1,
                -textLeft
                    - 18,
                0,
                messageHeight
            ),
            Font = Enum.Font.Gotham,
            Text = messageValue,
            TextSize = 11,
            TextColor3 = theme.MutedText,
            TextTransparency = 1,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 203,
        }, card)

        local closeButton = new("TextButton", {
            Name = "Close",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(
                1,
                -31,
                0,
                7
            ),
            Size = UDim2.fromOffset(
                24,
                24
            ),
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            Text = "",
            TextSize = 15,
            TextColor3 = theme.MutedText,
            TextTransparency = 1,
            ZIndex = 204,
        }, card)

        local toastCloseIcon = createImageIcon(
            closeButton,
            "x",
            {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(14, 14),
                ImageColor3 = theme.MutedText,
                ImageTransparency = 0.16,
                ZIndex = 205,
            }
        )

        -- The timer lives under the text column instead of spanning beneath the
        -- icon/rail. It reads more like subtle status feedback than decoration.
        local progressTrack = new("Frame", {
            Name = "ProgressTrack",
            BackgroundColor3 = theme.Surface3,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(
                0,
                1
            ),
            Position = UDim2.new(
                0,
                textLeft,
                1,
                -9
            ),
            Size = UDim2.new(
                1,
                -textLeft
                    - 16,
                0,
                2
            ),
            ZIndex = 202,
        }, card)
        corner(progressTrack, 3)

        local progress = new("Frame", {
            Name = "Progress",
            BackgroundColor3 = accentColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromScale(
                1,
                1
            ),
            ZIndex = 203,
        }, progressTrack)
        corner(progress, 3)

        local closed = false
        local toast = {}
        local toastConnections = {}

        local function connectToast(
            signal,
            callback
        )
            local connection =
                signal:Connect(
                    callback
                )

            toastConnections[
                #toastConnections + 1
            ] = connection

            return connection
        end

        local function disconnectToastConnections()
            for index = #toastConnections, 1, -1 do
                local connection =
                    toastConnections[index]

                toastConnections[index] =
                    nil

                pcall(function()
                    connection:Disconnect()
                end)
            end
        end

        function toast:Close()
            if closed then
                return
            end

            closed = true
            disconnectToastConnections()

            TweenService:Create(
                card,
                TweenInfo.new(
                    0.15,
                    Enum.EasingStyle.Quad,
                    Enum.EasingDirection.In
                ),
                {
                    Size = UDim2.fromOffset(
                        toastWidth,
                        0
                    ),
                    BackgroundTransparency = 1,
                }
            ):Play()

            for _, object in ipairs({
                accent,
                iconTile,
                dot,
                progressTrack,
                progress,
            }) do
                TweenService:Create(
                    object,
                    TweenInfo.new(0.10),
                    {
                        BackgroundTransparency = 1,
                    }
                ):Play()
            end

            for _, object in ipairs({
                toastTitle,
                toastText,
                closeButton,
            }) do
                TweenService:Create(
                    object,
                    TweenInfo.new(0.10),
                    {
                        TextTransparency = 1,
                    }
                ):Play()
            end

            task.delay(
                0.17,
                function()
                    if card
                        and card.Parent then

                        card:Destroy()
                    end
                end
            )
        end

        connectToast(
            closeButton.MouseButton1Click,
            function()
                toast:Close()
            end
        )

        connectToast(
            closeButton.MouseEnter,
            function()
                TweenService:Create(
                    closeButton,
                    TweenInfo.new(0.09),
                    {
                        TextColor3 = theme.Text,
                    }
                ):Play()
            end
        )

        connectToast(
            closeButton.MouseLeave,
            function()
                TweenService:Create(
                    closeButton,
                    TweenInfo.new(0.09),
                    {
                        TextColor3 = theme.MutedText,
                    }
                ):Play()
            end
        )

        TweenService:Create(
            card,
            TweenInfo.new(
                0.18,
                Enum.EasingStyle.Quart,
                Enum.EasingDirection.Out
            ),
            {
                Size = UDim2.fromOffset(
                    toastWidth,
                    height
                ),
                BackgroundTransparency = 0.005,
            }
        ):Play()

        TweenService:Create(
            accent,
            TweenInfo.new(0.13),
            {
                BackgroundTransparency = 0.04,
            }
        ):Play()

        TweenService:Create(
            iconTile,
            TweenInfo.new(0.13),
            {
                BackgroundTransparency = 0.89,
            }
        ):Play()

        TweenService:Create(
            dot,
            TweenInfo.new(0.13),
            {
                BackgroundTransparency = 0,
            }
        ):Play()

        TweenService:Create(
            toastTitle,
            TweenInfo.new(0.13),
            {
                TextTransparency = 0,
            }
        ):Play()

        TweenService:Create(
            toastText,
            TweenInfo.new(0.13),
            {
                TextTransparency = 0,
            }
        ):Play()

        TweenService:Create(
            closeButton,
            TweenInfo.new(0.13),
            {
                TextTransparency = 0.16,
            }
        ):Play()

        TweenService:Create(
            progressTrack,
            TweenInfo.new(0.13),
            {
                BackgroundTransparency = 0.58,
            }
        ):Play()

        TweenService:Create(
            progress,
            TweenInfo.new(0.13),
            {
                BackgroundTransparency = 0.12,
            }
        ):Play()

        task.delay(
            0.18,
            function()
                if closed
                    or not progress.Parent then

                    return
                end

                TweenService:Create(
                    progress,
                    TweenInfo.new(
                        math.max(
                            0.1,
                            duration - 0.18
                        ),
                        Enum.EasingStyle.Linear
                    ),
                    {
                        Size = UDim2.new(
                            0,
                            0,
                            1,
                            0
                        ),
                    }
                ):Play()
            end
        )

        task.delay(
            duration,
            function()
                toast:Close()
            end
        )

        return toast
    end

    function window:SetStatus(text, tone)
        statusText.Text = tostring(text or "")
        if tone == "danger" then
            statusDot.BackgroundColor3 = theme.Danger
        elseif tone == "warning" then
            statusDot.BackgroundColor3 = theme.Warning
        elseif tone == "muted" then
            statusDot.BackgroundColor3 = theme.MutedText
        else
            statusDot.BackgroundColor3 = theme.Success
        end
    end

    function window:SetPhase(text, tone)
        phasePill.Text = tostring(text or "")
        if tone == "danger" then
            phasePill.TextColor3 = theme.Danger
        elseif tone == "warning" then
            phasePill.TextColor3 = theme.Warning
        elseif tone == "muted" then
            phasePill.TextColor3 = theme.MutedText
        else
            phasePill.TextColor3 = theme.Success
        end
    end

    function window:SetTitle(text)
        title.Text = tostring(text or "")
    end

    local function applyHeaderLayout()
        local width = host.AbsoluteSize.X
        local minimized = window._minimized == true
        local phaseVisible = width >= (minimized and 500 or 610)
        local titleRightPadding = headerButtonSpace + (phaseVisible and 138 or 10)
        phasePill.Visible = phaseVisible

        if minimized then
            title.Position = UDim2.fromOffset(22, 0)
            title.Size = UDim2.new(1, -(22 + titleRightPadding), 1, 0)
            title.TextSize = config.MinimizedTitleTextSize or 23
            title.Font = Enum.Font.GothamBold
            subtitle.Visible = false
        else
            title.Position = UDim2.fromOffset(20, 8)
            title.Size = UDim2.new(1, -(20 + titleRightPadding), 0, 25)
            subtitle.Size = UDim2.new(1, -(20 + titleRightPadding), 0, 17)
            title.TextSize = config.TitleTextSize or 19
            title.Font = Enum.Font.GothamBold
            subtitle.Visible = width >= 680 and subtitleText ~= ""
        end
    end

    -- Responsive system
    function window:_applyResponsive()
        if self._destroyed then
            return
        end

        local width = host.AbsoluteSize.X
        local compact = width < (config.SidebarBreakpoint or 720)
        local sidebarWidth = compact and 64 or 180

        sidebar.Size = UDim2.new(0, sidebarWidth, 1, 0)
        content.Position = UDim2.fromOffset(sidebarWidth, 0)
        content.Size = UDim2.new(1, -sidebarWidth, 1, 0)

        applyHeaderLayout()

        for _, tab in ipairs(self.Tabs) do
            if tab.NavLabel then
                tab.NavLabel.Visible = not compact
            end
            if tab.NavIcon then
                if tab.NavIcon:IsA("ImageLabel") then
                    tab.NavIcon.AnchorPoint =
                        Vector2.new(0.5, 0.5)
                    tab.NavIcon.Position =
                        compact
                        and UDim2.fromScale(0.5, 0.5)
                        or UDim2.new(0, 17, 0.5, 0)
                    tab.NavIcon.Size =
                        compact
                        and UDim2.fromOffset(21, 21)
                        or UDim2.fromOffset(19, 19)
                else
                    tab.NavIcon.Size =
                        compact
                        and UDim2.fromScale(1, 1)
                        or UDim2.fromOffset(34, 40)
                    tab.NavIcon.Position =
                        UDim2.fromOffset(0, 0)
                    tab.NavIcon.TextXAlignment =
                        Enum.TextXAlignment.Center
                end
            end
            if tab._relayout then
                task.defer(tab._relayout)
            end
        end
    end

    -- Tabs
    function window:AddTab(name, icon)
        name = tostring(name or "Tab")
        local iconSpec = KiraUI.ResolveIcon(icon)
        local fallbackIconText =
            not iconSpec
            and tostring(icon or "")
            or ""

        local tab = {
            Name = name,
            Sections = {},
            Window = self,
        }

        local button = new("TextButton", {
            Name = "Tab_" .. name,
            BackgroundColor3 = theme.Surface,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 42),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 14,
        }, nav)
        corner(button, 10)
        local indicator = new("Frame", {
            Name = "ActiveIndicator",
            BackgroundColor3 = theme.Accent:Lerp(theme.Text, 0.42),
            BorderSizePixel = 0,
            Position = UDim2.new(0, 2, 0.5, -10),
            Size = UDim2.fromOffset(3, 20),
            Visible = false,
            ZIndex = 15,
        }, button)
        corner(indicator, 3)
        local tabStroke = outline(button, theme.Accent, 1)
        local tabGradient = new("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.new(0.90, 0.91, 0.98)),
            }),
            Rotation = 0,
            Enabled = false,
        }, button)

        local iconLabel

        if iconSpec then
            iconLabel = createImageIcon(
                button,
                icon,
                {
                    Name = "Icon",
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(0, 17, 0.5, 0),
                    Size = UDim2.fromOffset(19, 19),
                    ImageColor3 = theme.MutedText,
                    ZIndex = 15,
                }
            )
        else
            iconLabel = new("TextLabel", {
                Name = "Icon",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.fromOffset(34, 42),
                Font = Enum.Font.GothamBold,
                Text = fallbackIconText,
                TextSize = 14,
                TextColor3 = theme.MutedText,
                ZIndex = 15,
            }, button)
        end

        local nameLabel = new("TextLabel", {
            Name = "Name",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(38, 0),
            Size = UDim2.new(1, -46, 1, 0),
            Font = Enum.Font.GothamMedium,
            Text = name,
            TextSize = 13,
            TextColor3 = theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 15,
        }, button)

        local page = new("ScrollingFrame", {
            Name = "Page_" .. name,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(1, 1),
            CanvasSize = UDim2.fromOffset(0, 0),
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = theme.Border,
            ScrollBarImageTransparency = 0.15,
            Visible = false,
            ZIndex = 13,
        }, content)

        tab.NavButton = button
        tab.NavIndicator = indicator
        tab.NavStroke = tabStroke
        tab.NavGradient = tabGradient
        tab.NavIcon = iconLabel
        tab.NavLabel = nameLabel
        tab.Page = page

        window:_connect(button.MouseEnter, function()
            if window._activeTab ~= tab then
                TweenService:Create(
                    button,
                    TweenInfo.new(0.12, Enum.EasingStyle.Quad),
                    { BackgroundColor3 = theme.Surface2 }
                ):Play()
                if tab.NavIcon:IsA("ImageLabel") then
                    tab.NavIcon.ImageColor3 = theme.Text
                else
                    tab.NavIcon.TextColor3 = theme.Text
                end
                tab.NavLabel.TextColor3 = theme.Text
            end
        end)

        window:_connect(button.MouseLeave, function()
            if window._activeTab ~= tab then
                TweenService:Create(
                    button,
                    TweenInfo.new(0.12, Enum.EasingStyle.Quad),
                    { BackgroundColor3 = theme.Surface }
                ):Play()
                if tab.NavIcon:IsA("ImageLabel") then
                    tab.NavIcon.ImageColor3 = theme.MutedText
                else
                    tab.NavIcon.TextColor3 = theme.MutedText
                end
                tab.NavLabel.TextColor3 = theme.MutedText
            end
        end)

        local function relayout()
            if window._destroyed or not page.Parent then
                return
            end

            local pageWidth = page.AbsoluteSize.X
            if pageWidth <= 0 then
                return
            end

            local outerPadding = 12
            local gap = 10
            local usable = math.max(100, pageWidth - (outerPadding * 2))
            local twoColumns = usable >= (config.SectionBreakpoint or 660)
            local columnWidth = twoColumns and ((usable - gap) / 2) or usable
            local y1 = outerPadding
            local y2 = outerPadding

            for _, section in ipairs(tab.Sections) do
                local sectionHeight = section.Frame.Size.Y.Offset
                local full = (section.Span == "full" or section.Span == 2)

                if not twoColumns or full then
                    local y = twoColumns and math.max(y1, y2) or y1
                    section.Frame.Position = UDim2.fromOffset(outerPadding, y)
                    section.Frame.Size = UDim2.fromOffset(usable, sectionHeight)
                    local nextY = y + sectionHeight + gap
                    y1 = nextY
                    y2 = nextY
                else
                    if y1 <= y2 then
                        section.Frame.Position = UDim2.fromOffset(outerPadding, y1)
                        section.Frame.Size = UDim2.fromOffset(columnWidth, sectionHeight)
                        y1 = y1 + sectionHeight + gap
                    else
                        section.Frame.Position = UDim2.fromOffset(outerPadding + columnWidth + gap, y2)
                        section.Frame.Size = UDim2.fromOffset(columnWidth, sectionHeight)
                        y2 = y2 + sectionHeight + gap
                    end
                end
            end

            local bottom = math.max(y1, y2)
            page.CanvasSize = UDim2.fromOffset(0, math.max(0, bottom + outerPadding - gap))
        end

        tab._relayout = relayout

        window:_connect(page:GetPropertyChangedSignal("AbsoluteSize"), function()
            task.defer(relayout)
        end)

        function tab:AddSection(sectionName, options)
            options = options or {}
            local section = {
                Name = tostring(sectionName or "Section"),
                Span = options.Span or 1,
                Tab = self,
            }

            local frame = new("Frame", {
                Name = "Section_" .. section.Name,
                BackgroundColor3 = theme.Surface2,
                BackgroundTransparency = layerGlass,
                BorderSizePixel = 0,
                Size = UDim2.fromOffset(300, 72),
                ZIndex = 14,
            }, page)
            corner(frame, 13)
            stroke(frame, theme.Border, 0.50, 1)
            new("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.new(0.94, 0.95, 0.98)),
                }),
                Rotation = 90,
            }, frame)

            local headerLabel = new("TextLabel", {
                Name = "Header",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(12, 7),
                Size = UDim2.new(1, -24, 0, 23),
                Font = Enum.Font.GothamBold,
                Text = section.Name,
                TextSize = 14,
                TextColor3 = theme.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 15,
            }, frame)

            new("Frame", {
                Name = "SectionDivider",
                BackgroundColor3 = theme.Border,
                BackgroundTransparency = 0.60,
                BorderSizePixel = 0,
                Position = UDim2.fromOffset(12, 33),
                Size = UDim2.new(1, -24, 0, 1),
                ZIndex = 15,
            }, frame)

            local controls = new("Frame", {
                Name = "Controls",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(12, 39),
                Size = UDim2.new(1, -24, 0, 0),
                ZIndex = 15,
            }, frame)

            local controlsLayout = new("UIListLayout", {
                Padding = UDim.new(0, 5),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, controls)

            section.Frame = frame
            section.Controls = controls
            section.Layout = controlsLayout
            section.Header = headerLabel

            local function updateSectionHeight()
                if not frame.Parent then
                    return
                end
                local contentHeight = controlsLayout.AbsoluteContentSize.Y
                controls.Size = UDim2.new(1, -24, 0, contentHeight)
                frame.Size = UDim2.new(frame.Size.X.Scale, frame.Size.X.Offset, 0, math.max(60, 39 + contentHeight + 10))
                task.defer(relayout)
            end

            window:_connect(controlsLayout:GetPropertyChangedSignal("AbsoluteContentSize"), updateSectionHeight)

            local function controlFrame(height)
                return new("Frame", {
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 0, height),
                    ZIndex = 16,
                }, controls)
            end

            local function attachVisibility(object, row, height)
                object.Visible = true

                function object:SetVisible(visible)
                    visible = visible ~= false

                    if self.Visible == visible then
                        return self
                    end

                    self.Visible = visible
                    row.Visible = visible
                    row.Size = UDim2.new(
                        1,
                        0,
                        0,
                        visible and height or 0
                    )

                    task.defer(updateSectionHeight)
                    return self
                end

                return object
            end

            function section:AddToggle(options)
                options = options or {}
                local object = makeValueObject(options.Default == true, options.Callback)
                local row = controlFrame(42)

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -64, 1, 0),
                    Font = Enum.Font.GothamMedium,
                    Text = tostring(options.Text or options.Name or "Toggle"),
                    TextSize = 13,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local switch = new("TextButton", {
                    BackgroundColor3 = theme.Border,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(48, 26),
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)
                corner(switch, 20)

                local knob = new("Frame", {
                    BackgroundColor3 = theme.Text,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(4, 4),
                    Size = UDim2.fromOffset(18, 18),
                    ZIndex = 18,
                }, switch)
                corner(knob, 20)

                local function render(animated)
                    local active = object.Value
                    local targetColor = active and theme.Accent or theme.Border
                    local targetPos = active and UDim2.new(1, -22, 0, 4) or UDim2.fromOffset(4, 4)
                    if animated then
                        TweenService:Create(switch, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {
                            BackgroundColor3 = targetColor,
                        }):Play()
                        TweenService:Create(knob, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {
                            Position = targetPos,
                        }):Play()
                    else
                        switch.BackgroundColor3 = targetColor
                        knob.Position = targetPos
                    end
                end

                function object:SetValue(value, silent)
                    value = value == true
                    if self.Value == value then
                        return self
                    end
                    self.Value = value
                    render(true)
                    if not silent then
                        self:_emit(value)
                    end
                    return self
                end

                window:_connect(switch.MouseButton1Click, function()
                    object:SetValue(not object.Value)
                end)

                render(false)
                object.Instance = row
                object.Switch = switch
                object.Label = label
                return window:_maybeRegisterConfig(object, options)
            end

            function section:AddLockMode(options)
                options = options or {}
                local object = makeValueObject(options.Default ~= false, options.Callback)
                local row = controlFrame(68)

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.Gotham,
                    Text = string.upper(tostring(options.Text or options.Name or "Mode")),
                    TextSize = 10,
                    TextColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local displayBox = new("TextLabel", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 22),
                    Size = UDim2.new(1, -142, 0, 36),
                    Font = Enum.Font.GothamMedium,
                    Text = "",
                    TextSize = 11,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)
                corner(displayBox, 8)
                stroke(displayBox, theme.Border, 0.5, 1)
                padding(displayBox, 11, 11, 0, 0)

                local modeButton = new("TextButton", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, 0, 0, 22),
                    Size = UDim2.fromOffset(128, 36),
                    Font = Enum.Font.GothamBold,
                    Text = "",
                    TextSize = 10,
                    TextColor3 = theme.Text,
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)
                corner(modeButton, 8)

                local function render()
                    local locked = object.Value == true
                    displayBox.Text = locked
                        and tostring(options.LockedText or "Same settings")
                        or tostring(options.CustomText or "Custom settings")
                    modeButton.Text = locked
                        and tostring(options.LockedButtonText or "LOCKED")
                        or tostring(options.CustomButtonText or "CUSTOM")
                    modeButton.BackgroundColor3 = locked and theme.AccentSoft or theme.Surface3
                    modeButton.TextColor3 = locked and theme.Text or theme.Warning
                end

                function object:SetValue(value, silent)
                    value = value == true
                    if self.Value == value then
                        render()
                        return self
                    end
                    self.Value = value
                    render()
                    if not silent then
                        self:_emit(value)
                    end
                    return self
                end

                function object:SetLocked(value, silent)
                    return self:SetValue(value, silent)
                end

                function object:IsLocked()
                    return self.Value == true
                end

                window:_connect(modeButton.MouseButton1Click, function()
                    object:SetValue(not object.Value)
                end)

                window:_connect(displayBox.InputBegan, function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch then
                        object:SetValue(not object.Value)
                    end
                end)

                render()
                object.Instance = row
                object.Label = label
                object.DisplayBox = displayBox
                object.ModeButton = modeButton
                object.LockButton = modeButton
                return window:_maybeRegisterConfig(object, options)
            end

            section.AddLockToggle = section.AddLockMode
            section.AddModeSwitch = section.AddLockMode

            function section:AddSlider(options)
                options = options or {}
                local minValue = tonumber(options.Min) or 0
                local maxValue = tonumber(options.Max) or 100
                local step = tonumber(options.Step) or 1
                if maxValue < minValue then
                    minValue, maxValue = maxValue, minValue
                end

                local default = clamp(tonumber(options.Default) or minValue, minValue, maxValue)
                default = roundToStep(default, minValue, step)

                local object = makeValueObject(default, options.Callback)
                local row = controlFrame(68)

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, -100, 0, 24),
                    Font = Enum.Font.GothamMedium,
                    Text = tostring(options.Text or options.Name or "Slider"),
                    TextSize = 13,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local valueLabel = new("TextLabel", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, 0, 0, 0),
                    Size = UDim2.fromOffset(86, 24),
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    TextColor3 = theme.Text,
                    ZIndex = 17,
                }, row)
                corner(valueLabel, 7)
                outline(valueLabel, theme.Border, 0.55)

                local trackHitbox = new("TextButton", {
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 31),
                    Size = UDim2.new(1, 0, 0, 34),
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)

                local track = new("Frame", {
                    BackgroundColor3 = theme.Border,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.new(1, 0, 0, 6),
                    ZIndex = 18,
                }, trackHitbox)
                corner(track, 10)

                local fill = new("Frame", {
                    BackgroundColor3 = theme.Accent,
                    BorderSizePixel = 0,
                    Size = UDim2.fromScale(0, 1),
                    ZIndex = 19,
                }, track)
                corner(fill, 10)

                local knob = new("Frame", {
                    BackgroundColor3 = theme.Text,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0, 0.5),
                    Size = UDim2.fromOffset(16, 16),
                    ZIndex = 20,
                }, track)
                corner(knob, 20)
                stroke(knob, theme.Accent, 0.05, 2)

                local suffix = tostring(options.Suffix or "")
                local draggingSlider = false
                local dragInput
                local focusView

                -- RangeFocus only switches this window's ScreenGui. Original
                -- descendants, layout, config and transparency stay untouched.
                local function beginRangeFocus()
                    if not options.RangeFocus or focusView then return end
                    local overlay = new("ScreenGui", {
                        Name = "KiraRangeFocus",
                        ResetOnSpawn = false,
                        IgnoreGuiInset = true,
                        DisplayOrder = gui.DisplayOrder + 1,
                        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
                    }, gui.Parent)
                    local bar = track:Clone()
                    for _, child in ipairs(bar:GetChildren()) do
                        if child:IsA("GuiObject") then child:Destroy() end
                    end
                    bar.AnchorPoint = Vector2.zero
                    bar.Position = UDim2.fromOffset(track.AbsolutePosition.X, track.AbsolutePosition.Y)
                    bar.Size = UDim2.fromOffset(track.AbsoluteSize.X, track.AbsoluteSize.Y)
                    bar.Parent = overlay
                    local focusedFill = fill:Clone()
                    focusedFill.Parent = bar
                    local focusedKnob = knob:Clone()
                    focusedKnob.Parent = bar
                    local number = valueLabel:Clone()
                    number.BackgroundTransparency = 1
                    number.AnchorPoint = Vector2.new(0.5, 0)
                    number.Position = UDim2.fromOffset(
                        track.AbsolutePosition.X + track.AbsoluteSize.X / 2,
                        track.AbsolutePosition.Y + track.AbsoluteSize.Y + 10)
                    number.Parent = overlay
                    focusView = {Gui = overlay, Fill = focusedFill, Knob = focusedKnob,
                        Number = number, Enabled = gui.Enabled}
                    gui.Enabled = false
                end

                local function endRangeFocus()
                    if not focusView then return end
                    local saved = focusView
                    focusView = nil
                    gui.Enabled = saved.Enabled
                    saved.Gui:Destroy()
                end

                local function ratioForValue(value)
                    if maxValue == minValue then
                        return 0
                    end
                    return clamp((value - minValue) / (maxValue - minValue), 0, 1)
                end

                local function render()
                    local ratio = ratioForValue(object.Value)
                    fill.Size = UDim2.new(ratio, 0, 1, 0)
                    knob.Position = UDim2.new(ratio, 0, 0.5, 0)
                    valueLabel.Text = formatNumber(object.Value, step) .. suffix
                    if focusView then
                        focusView.Fill.Size = fill.Size
                        focusView.Knob.Position = knob.Position
                        focusView.Number.Text = valueLabel.Text
                    end
                end

                function object:SetValue(value, silent)
                    value = clamp(tonumber(value) or minValue, minValue, maxValue)
                    value = roundToStep(value, minValue, step)
                    if self.Value == value then
                        return self
                    end
                    self.Value = value
                    render()
                    if not silent then
                        self:_emit(value)
                    end
                    return self
                end

                local function setFromX(x)
                    local absoluteX = track.AbsolutePosition.X
                    local width = math.max(1, track.AbsoluteSize.X)
                    local ratio = clamp((x - absoluteX) / width, 0, 1)
                    object:SetValue(minValue + (maxValue - minValue) * ratio)
                end

                local function stopDrag()
                    if not draggingSlider then return end
                    draggingSlider = false
                    dragInput = nil
                    endRangeFocus()
                    if window._endSliderDrag == stopDrag then
                        window._endSliderDrag = nil
                    end
                    if options.OnDragEnded then safeCall(options.OnDragEnded, object.Value) end
                end

                window:_connect(trackHitbox.InputBegan, function(input)
                    if draggingSlider then return end
                    if input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch then
                        if window._endSliderDrag then window._endSliderDrag() end
                        draggingSlider = true
                        dragInput = input
                        window._endSliderDrag = stopDrag
                        beginRangeFocus()
                        if options.OnDragStarted then safeCall(options.OnDragStarted, object.Value) end
                        setFromX(input.Position.X)
                    end
                end)

                window:_connect(UserInputService.InputChanged, function(input)
                    if not draggingSlider then return end
                    if (dragInput.UserInputType == Enum.UserInputType.MouseButton1
                        and input.UserInputType == Enum.UserInputType.MouseMovement)
                        or input == dragInput then
                        setFromX(input.Position.X)
                    end
                end)

                window:_connect(UserInputService.InputEnded, function(input)
                    if input == dragInput or (dragInput
                        and dragInput.UserInputType == Enum.UserInputType.MouseButton1
                        and input.UserInputType == Enum.UserInputType.MouseButton1) then
                        stopDrag()
                    end
                end)
                window:_connect(UserInputService.WindowFocusReleased, stopDrag)
                window:_connect(row.Destroying, stopDrag)
                window:_connect(gui.Destroying, stopDrag)

                render()
                object.Instance = row
                object.Label = label
                attachVisibility(object, row, 68)
                return window:_maybeRegisterConfig(object, options)
            end

            function section:AddInput(options)
                options = options or {}
                local numeric = options.Numeric == true or options.Number == true
                local step = tonumber(options.Step)
                local minValue = tonumber(options.Min)
                local maxValue = tonumber(options.Max)
                if minValue and maxValue and maxValue < minValue then
                    minValue, maxValue = maxValue, minValue
                end

                local function trimNumberText(text)
                    text = tostring(text or "")
                    if text:find("%.") then
                        text = text:gsub("0+$", ""):gsub("%.$", "")
                    end
                    return text
                end

                local function normalizeInputValue(value, fallback)
                    if not numeric then
                        return tostring(value or ""), true
                    end

                    local text = tostring(value or "")
                    local number = tonumber(text)
                    if number == nil or number ~= number or math.abs(number) == math.huge then
                        return fallback, false
                    end

                    if minValue then
                        number = math.max(minValue, number)
                    end
                    if maxValue then
                        number = math.min(maxValue, number)
                    end
                    if step and step > 0 then
                        number = roundToStep(number, minValue or 0, step)
                    end

                    return number, true
                end

                local default, hasDefault = normalizeInputValue(options.Default, nil)
                if not hasDefault then
                    default = numeric and (minValue or 0) or ""
                end

                local object = makeValueObject(default, options.Callback)
                local row = controlFrame(62)

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.Gotham,
                    Text = string.upper(tostring(options.Text or options.Name or "Input")),
                    TextSize = 10,
                    TextColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local box = new("TextBox", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 22),
                    Size = UDim2.new(1, 0, 0, 36),
                    Font = Enum.Font.GothamMedium,
                    Text = "",
                    PlaceholderText = tostring(options.Placeholder or (numeric and "Enter number..." or "Enter text...")),
                    TextSize = 11,
                    TextColor3 = theme.Text,
                    PlaceholderColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = options.ClearTextOnFocus == true,
                    TextEditable = options.ReadOnly ~= true,
                    ZIndex = 17,
                }, row)
                corner(box, 8)
                local boxStroke = outline(box, theme.Border, 0.5)
                padding(box, 11, 11, 0, 0)

                window:_connect(box.Focused, function()
                    boxStroke.Color = theme.Accent:Lerp(theme.Text, 0.28)
                    boxStroke.Transparency = 0.12
                end)

                window:_connect(box.FocusLost, function()
                    boxStroke.Color = theme.Border
                    boxStroke.Transparency = 0.5
                end)

                local function formatValue(value)
                    if not numeric then
                        return tostring(value or "")
                    end
                    if step and step > 0 then
                        return trimNumberText(formatNumber(value, step))
                    end
                    return trimNumberText(tostring(value or 0))
                end

                local function render()
                    box.Text = formatValue(object.Value)
                end

                function object:SetValue(value, silent)
                    local normalized, ok = normalizeInputValue(value, self.Value)
                    if not ok then
                        render()
                        return self
                    end
                    if self.Value == normalized then
                        render()
                        return self
                    end
                    self.Value = normalized
                    render()
                    if not silent then
                        self:_emit(normalized)
                    end
                    return self
                end

                function object:SetText(text, silent)
                    return self:SetValue(text, silent)
                end

                function object:GetText()
                    return box.Text
                end

                function object:GetNumber()
                    return tonumber(self.Value)
                end

                window:_connect(box.FocusLost, function()
                    object:SetValue(box.Text)
                end)

                render()
                object.Instance = row
                object.Label = label
                object.Box = box
                return window:_maybeRegisterConfig(object, options)
            end

            section.AddTextBox = section.AddInput
            section.AddTextbox = section.AddInput

            -- Searchable free-text dropdown.
            --
            -- Behaves like a normal text input, but while focused it filters
            -- dynamic suggestions. Clicking the arrow with an empty query
            -- opens the full list. Clicking one suggestion fills the input.
            --
            -- Useful for values that may appear/disappear at runtime, such as
            -- workspace.Items objects and "<Player> Body" models.
            function section:AddSearchDropdown(options)
                options = options or {}

                local default =
                    tostring(
                        options.Default
                        or options.Value
                        or ""
                    )

                local object =
                    makeValueObject(
                        default,
                        options.Callback
                    )

                local row =
                    controlFrame(62)

                local label =
                    new("TextLabel", {
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(0, 0),
                        Size = UDim2.new(1, 0, 0, 18),
                        Font = Enum.Font.Gotham,
                        Text =
                            string.upper(
                                tostring(
                                    options.Text
                                    or options.Name
                                    or "Search"
                                )
                            ),
                        TextSize = 10,
                        TextColor3 = theme.MutedText,
                        TextXAlignment =
                            Enum.TextXAlignment.Left,
                        TextTruncate =
                            Enum.TextTruncate.AtEnd,
                        ZIndex = 17,
                    }, row)

                local box =
                    new("TextBox", {
                        BackgroundColor3 = theme.Surface3,
                        BorderSizePixel = 0,
                        Position = UDim2.fromOffset(0, 22),
                        Size = UDim2.new(1, 0, 0, 36),
                        Font = Enum.Font.GothamMedium,
                        Text = default,
                        PlaceholderText =
                            tostring(
                                options.Placeholder
                                or "Gõ để tìm..."
                            ),
                        TextSize = 11,
                        TextColor3 = theme.Text,
                        PlaceholderColor3 = theme.MutedText,
                        TextXAlignment =
                            Enum.TextXAlignment.Left,
                        ClearTextOnFocus = false,
                        MultiLine = false,
                        ZIndex = 17,
                    }, row)

                corner(box, 8)
                stroke(box, theme.Border, 0.5, 1)
                padding(box, 11, 38, 0, 0)

                local arrowButton =
                    new("TextButton", {
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        AnchorPoint = Vector2.new(1, 0),
                        Position = UDim2.new(1, 0, 0, 22),
                        Size = UDim2.fromOffset(36, 36),
                        Text = "",
                        AutoButtonColor = false,
                        ZIndex = 20,
                    }, row)

                local arrow =
                    createImageIcon(
                        arrowButton,
                        (
                            KiraUI.ResolveIcon(
                                options.ArrowIcon
                            )
                            and options.ArrowIcon
                            or "chevron-down"
                        ),
                        {
                            AnchorPoint =
                                Vector2.new(
                                    0.5,
                                    0.5
                                ),
                            Position =
                                UDim2.fromScale(
                                    0.5,
                                    0.5
                                ),
                            Size =
                                UDim2.fromOffset(
                                    16,
                                    16
                                ),
                            ImageColor3 =
                                theme.MutedText,
                            ZIndex = 21,
                        }
                    )

                local popup = nil
                local dropdownApi = {}
                local suppressTextSignal = false

                -- FocusLost can fire before a popup suggestion's click event.
                -- A serial cancels the delayed FocusLost close whenever the
                -- user actually interacts with the arrow or a suggestion.
                local interactionSerial = 0

                local function getOptions()
                    local values

                    if type(options.Values)
                        == "function"
                    then
                        local ok, result =
                            pcall(options.Values)

                        values =
                            ok
                            and result
                            or {}
                    elseif type(options.Provider)
                        == "function"
                    then
                        local ok, result =
                            pcall(options.Provider)

                        values =
                            ok
                            and result
                            or {}
                    else
                        values =
                            options.Values
                            or options.Options
                            or {}
                    end

                    local out = {}
                    local seen = {}

                    for _, value in ipairs(
                        values or {}
                    ) do
                        local text =
                            tostring(value or "")

                        if text ~= ""
                            and not seen[text]
                        then
                            seen[text] = true
                            out[#out + 1] = text
                        end
                    end

                    table.sort(
                        out,
                        function(a, b)
                            return string.lower(a)
                                < string.lower(b)
                        end
                    )

                    return out
                end

                local function filterOptions(query)
                    query =
                        string.lower(
                            tostring(query or "")
                        )

                    local values =
                        getOptions()

                    if query == "" then
                        return values
                    end

                    local prefix = {}
                    local contains = {}

                    for _, value in ipairs(values) do
                        local lower =
                            string.lower(value)

                        local found =
                            string.find(
                                lower,
                                query,
                                1,
                                true
                            )

                        if found == 1 then
                            prefix[#prefix + 1] =
                                value
                        elseif found then
                            contains[#contains + 1] =
                                value
                        end
                    end

                    for _, value in ipairs(
                        contains
                    ) do
                        prefix[#prefix + 1] =
                            value
                    end

                    return prefix
                end

                local function close()
                    if popup then
                        popup:Destroy()
                        popup = nil
                    end

                    dismissLayer.Visible = false
                    arrow.Rotation = 0

                    if window._openDropdown
                        == dropdownApi
                    then
                        window._openDropdown =
                            nil
                    end
                end

                function dropdownApi:Close()
                    close()
                end

                local function setBoxText(value)
                    suppressTextSignal = true
                    box.Text =
                        tostring(value or "")
                    suppressTextSignal = false
                end

                function object:SetValue(value, silent)
                    value =
                        tostring(value or "")

                    if self.Value == value then
                        setBoxText(value)
                        return self
                    end

                    self.Value = value
                    setBoxText(value)

                    if not silent then
                        self:_emit(value)
                    end

                    return self
                end

                function object:SetText(value, silent)
                    return self:SetValue(
                        value,
                        silent
                    )
                end

                function object:GetText()
                    return tostring(
                        self.Value or ""
                    )
                end

                function object:SetValues(values)
                    options.Values =
                        values or {}
                    options.Provider = nil
                    return self
                end

                local function renderPopup(query)
                    if popup then
                        popup:Destroy()
                        popup = nil
                    end

                    local values =
                        filterOptions(query)

                    local itemHeight = 30
                    local maxVisibleItems =
                        tonumber(
                            options.MaxVisibleItems
                        ) or 7

                    local visibleCount =
                        math.max(
                            1,
                            math.min(
                                #values,
                                maxVisibleItems
                            )
                        )

                    local popupHeight =
                        visibleCount
                            * itemHeight
                        + 8

                    local desiredHeight = popupHeight
                    local minWidth = tonumber(options.MinPopupWidth) or 180
                    local x, y, popupWidth
                    x, y, popupWidth, popupHeight = menuGeometry(box, minWidth, desiredHeight)

                    popup =
                        new("ScrollingFrame", {
                            Name =
                                "SearchDropdownPopup",
                            BackgroundColor3 =
                                theme.Surface3,
                            BackgroundTransparency = popupGlass,
                            BorderSizePixel = 0,
                            Position =
                                UDim2.fromOffset(
                                    x,
                                    y
                                ),
                            Size =
                                UDim2.fromOffset(
                                    popupWidth,
                                    popupHeight
                                ),
                            CanvasSize =
                                UDim2.fromOffset(
                                    0,
                                    math.max(
                                        0,
                                        #values
                                            * itemHeight
                                            + 8
                                    )
                                ),
                            ScrollBarThickness = 2,
                            ScrollBarImageColor3 =
                                theme.Border,
                            ScrollBarImageTransparency =
                                0.1,
                            ZIndex = 910,
                        }, portal)

                    bindMenuPlacement(popup, box, minWidth, desiredHeight)
                    corner(popup, 10)
                    stroke(
                        popup,
                        theme.Border,
                        0.18,
                        1
                    )
                    padding(
                        popup,
                        4,
                        4,
                        4,
                        4
                    )

                    new("UIListLayout", {
                        Padding = UDim.new(0, 0),
                        SortOrder =
                            Enum.SortOrder.LayoutOrder,
                    }, popup)

                    if #values == 0 then
                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Size =
                                UDim2.new(
                                    1,
                                    0,
                                    0,
                                    itemHeight
                                ),
                            Font = Enum.Font.Gotham,
                            Text =
                                tostring(
                                    options.EmptyText
                                    or "Không có kết quả"
                                ),
                            TextSize = 10,
                            TextColor3 =
                                theme.MutedText,
                            ZIndex = 911,
                        }, popup)
                    else
                        for _, value in ipairs(values) do
                            local item = createChoiceRow(popup, theme, value, itemHeight, false, value == object.Value)

                            window:_connect(
                                item.MouseButton1Click,
                                function()
                                    interactionSerial += 1

                                    object:SetValue(
                                        value
                                    )

                                    box:ReleaseFocus()
                                    close()
                                end
                            )
                        end
                    end

                    dismissLayer.Visible = true
                    arrow.Rotation = 180
                    window._openDropdown =
                        dropdownApi
                end

                local function open(query)
                    window:_closeDropdown()
                    renderPopup(query or "")
                end

                function object:Refresh()
                    if popup then
                        renderPopup(
                            box:IsFocused()
                            and box.Text
                            or ""
                        )
                    end

                    return self
                end

                window:_connect(
                    box.Focused,
                    function()
                        open(box.Text)
                    end
                )

                window:_connect(
                    box:GetPropertyChangedSignal(
                        "Text"
                    ),
                    function()
                        if suppressTextSignal
                            or not box:IsFocused()
                        then
                            return
                        end

                        -- Free-text is valid immediately, while suggestions
                        -- keep filtering live like a search engine.
                        object.Value =
                            tostring(box.Text or "")

                        object:_emit(
                            object.Value
                        )

                        renderPopup(
                            box.Text
                        )
                    end
                )

                window:_connect(
                    box.FocusLost,
                    function()
                        interactionSerial += 1

                        local mySerial =
                            interactionSerial

                        local lostText =
                            tostring(
                                box.Text or ""
                            )

                        -- Give a popup item / arrow click time to fire first.
                        -- If that interaction increments interactionSerial,
                        -- this stale FocusLost callback does nothing.
                        task.delay(
                            0.12,
                            function()
                                if mySerial
                                    ~= interactionSerial
                                then
                                    return
                                end

                                object:SetValue(
                                    lostText
                                )

                                close()
                            end
                        )
                    end
                )

                window:_connect(
                    arrowButton.MouseButton1Click,
                    function()
                        interactionSerial += 1

                        if window._openDropdown
                            == dropdownApi
                        then
                            close()
                        else
                            -- Arrow always shows the FULL live provider list,
                            -- regardless of the text currently in the box.
                            open("")
                        end
                    end
                )

                object.Instance = row
                object.Label = label
                object.Box = box
                object.ArrowButton =
                    arrowButton
                object.Close = close

                return window:_maybeRegisterConfig(
                    object,
                    options
                )
            end

            section.AddSearchInput =
                section.AddSearchDropdown
            section.AddComboInput =
                section.AddSearchDropdown

            function section:AddNumberMap(options)
                options = options or {}

                local minValue = tonumber(options.Min)
                local maxValue = tonumber(options.Max)
                local step = tonumber(options.Step) or 1
                local suffix = tostring(options.Suffix or "")

                if minValue and maxValue and maxValue < minValue then
                    minValue, maxValue = maxValue, minValue
                end

                local function trimNumberText(text)
                    text = tostring(text or "")
                    if text:find("%.") then
                        text = text:gsub("0+$", ""):gsub("%.$", "")
                    end
                    return text
                end

                local function normalizeBase(value, fallback)
                    local number = tonumber(tostring(value or ""))

                    if number == nil
                        or number ~= number
                        or math.abs(number) == math.huge
                    then
                        number = tonumber(fallback)
                    end

                    if number == nil then
                        number = minValue or 0
                    end

                    if minValue ~= nil then
                        number = math.max(minValue, number)
                    end

                    if maxValue ~= nil then
                        number = math.min(maxValue, number)
                    end

                    if step > 0 then
                        number = roundToStep(
                            number,
                            minValue or 0,
                            step
                        )
                    end

                    return number
                end

                local function formatValue(value)
                    return trimNumberText(
                        formatNumber(
                            normalizeBase(value, 0),
                            step
                        )
                    ) .. suffix
                end

                local function copyMap(values)
                    local out = {}

                    for key, value in pairs(values or {}) do
                        out[tostring(key)] =
                            normalizeBase(
                                value,
                                options.Default
                                    or options.Shared
                                    or 0
                            )
                    end

                    return out
                end

                local function copyItems(items)
                    local out = {}
                    local seen = {}

                    for _, item in ipairs(items or {}) do
                        local key
                        local text
                        local subText = ""
                        local itemMin
                        local itemMax
                        local disabled = false

                        if type(item) == "table" then
                            key =
                                item.Key
                                or item.Id
                                or item.Value
                                or item.Name
                                or item.Text
                                or item.Label

                            text =
                                item.Text
                                or item.Label
                                or item.Name
                                or key

                            subText =
                                tostring(
                                    item.SubText
                                    or item.Detail
                                    or ""
                                )

                            itemMin = tonumber(item.Min)
                            itemMax = tonumber(item.Max)
                            disabled = item.Disabled == true
                        else
                            key = item
                            text = item
                        end

                        key = tostring(key or "")
                        text = tostring(text or key)

                        if key ~= ""
                            and not seen[key]
                        then
                            seen[key] = true

                            out[#out + 1] = {
                                Key = key,
                                Text = text,
                                SubText = subText,
                                Min = itemMin,
                                Max = itemMax,
                                Disabled = disabled,
                            }
                        end
                    end

                    return out
                end

                local function readItems()
                    if type(options.Items) == "function" then
                        local ok, result = pcall(options.Items)
                        return copyItems(ok and result or {})
                    elseif type(options.Provider) == "function" then
                        local ok, result = pcall(options.Provider)
                        return copyItems(ok and result or {})
                    end

                    return copyItems(options.Items or {})
                end

                local state = {
                    Locked = options.Locked ~= false,
                    Shared =
                        normalizeBase(
                            options.Shared
                                or options.Default
                                or options.Value,
                            minValue or 0
                        ),
                    Values =
                        copyMap(
                            options.Values
                                or options.DefaultValues
                                or {}
                        ),
                    Items = readItems(),
                }

                local function findItem(key)
                    key = tostring(key or "")

                    for _, item in ipairs(state.Items) do
                        if item.Key == key then
                            return item
                        end
                    end

                    return nil
                end

                local function normalizeForItem(value, fallback, item)
                    local number = normalizeBase(value, fallback)

                    if item then
                        if item.Min ~= nil then
                            number = math.max(item.Min, number)
                        end

                        if item.Max ~= nil
                            and item.Max < math.huge
                        then
                            number = math.min(item.Max, number)
                        end
                    end

                    if step > 0 then
                        number = roundToStep(
                            number,
                            minValue or 0,
                            step
                        )
                    end

                    return number
                end

                local function getSharedBounds()
                    local dynamicMin = minValue
                    local dynamicMax = maxValue
                    local foundEnabled = false

                    for _, item in ipairs(state.Items) do
                        if not item.Disabled then
                            foundEnabled = true

                            if item.Min ~= nil then
                                dynamicMin =
                                    dynamicMin == nil
                                    and item.Min
                                    or math.max(
                                        dynamicMin,
                                        item.Min
                                    )
                            end

                            if item.Max ~= nil
                                and item.Max < math.huge
                            then
                                dynamicMax =
                                    dynamicMax == nil
                                    and item.Max
                                    or math.min(
                                        dynamicMax,
                                        item.Max
                                    )
                            end
                        end
                    end

                    if not foundEnabled then
                        return minValue, maxValue
                    end

                    return dynamicMin, dynamicMax
                end

                local function normalizeShared(value, fallback)
                    local number = normalizeBase(value, fallback)
                    local dynamicMin, dynamicMax = getSharedBounds()

                    if dynamicMin ~= nil then
                        number = math.max(dynamicMin, number)
                    end

                    if dynamicMax ~= nil then
                        number = math.min(dynamicMax, number)
                    end

                    if step > 0 then
                        number = roundToStep(
                            number,
                            minValue or 0,
                            step
                        )
                    end

                    return number
                end

                local function clampState()
                    state.Shared =
                        normalizeShared(
                            state.Shared,
                            state.Shared
                        )

                    for key, value in pairs(state.Values) do
                        state.Values[key] =
                            normalizeForItem(
                                value,
                                state.Shared,
                                findItem(key)
                            )
                    end
                end

                clampState()

                local function copyState()
                    -- Do not serialize provider-generated Items. This keeps config
                    -- clean and prevents stale item metadata from overriding the
                    -- current game's xN / SoldOut values on next load.
                    return {
                        Locked = state.Locked,
                        Shared = state.Shared,
                        Values = copyMap(state.Values),
                    }
                end

                local object =
                    makeValueObject(
                        copyState(),
                        options.Callback
                    )

                local row = controlFrame(68)
                local itemBoxes = {}

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.Gotham,
                    Text =
                        string.upper(
                            tostring(
                                options.Text
                                or options.Name
                                or "Number Map"
                            )
                        ),
                    TextSize = 10,
                    TextColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local sharedBox = new("TextBox", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 22),
                    Size = UDim2.new(1, -98, 0, 36),
                    Font = Enum.Font.GothamMedium,
                    Text = "",
                    PlaceholderText =
                        tostring(
                            options.Placeholder
                            or "Shared value"
                        ),
                    TextSize = 11,
                    TextColor3 = theme.Text,
                    PlaceholderColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ClearTextOnFocus = false,
                    ZIndex = 17,
                }, row)

                corner(sharedBox, 8)
                stroke(
                    sharedBox,
                    theme.Border,
                    0.5,
                    1
                )
                padding(sharedBox, 11, 11, 0, 0)

                local lockButton = new("TextButton", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, 0, 0, 22),
                    Size = UDim2.fromOffset(88, 36),
                    Font = Enum.Font.GothamBold,
                    Text = "",
                    TextSize = 10,
                    TextColor3 = theme.Text,
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)
                corner(lockButton, 8)

                local list = new("ScrollingFrame", {
                    Name = "NumberMapItems",
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 66),
                    Size = UDim2.new(1, 0, 0, 0),
                    CanvasSize = UDim2.fromOffset(0, 0),
                    ScrollBarThickness = 2,
                    ScrollBarImageColor3 = theme.Border,
                    ScrollBarImageTransparency = 0.1,
                    Visible = false,
                    ZIndex = 17,
                }, row)

                corner(list, 10)
                stroke(list, theme.Border, 0.35, 1)
                padding(list, 6, 6, 6, 6)

                local listLayout = new("UIListLayout", {
                    Padding = UDim.new(0, 6),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }, list)

                local function emit(silent)
                    object.Value = copyState()

                    if not silent then
                        object:_emit(copyState())
                    end
                end

                local function syncRowHeight()
                    local itemHeight = 42
                    local maxVisibleItems =
                        tonumber(options.MaxVisibleItems)
                        or 5

                    local listHeight =
                        state.Locked
                        and 0
                        or math.min(
                            math.max(
                                1,
                                #state.Items
                            )
                                * (itemHeight + 6)
                                + 6,
                            (
                                maxVisibleItems
                                * (itemHeight + 6)
                            ) + 6
                        )

                    list.Visible = not state.Locked
                    list.Size =
                        UDim2.new(
                            1,
                            0,
                            0,
                            listHeight
                        )

                    row.Size =
                        UDim2.new(
                            1,
                            0,
                            0,
                            state.Locked
                                and 68
                                or (72 + listHeight)
                        )

                    list.CanvasSize =
                        UDim2.fromOffset(
                            0,
                            math.max(
                                0,
                                listLayout.AbsoluteContentSize.Y
                                    + 12
                            )
                        )
                end

                local function renderItemBox(key, box)
                    local item = findItem(key)
                    local value = state.Values[key]

                    if value == nil then
                        value = state.Shared
                    end

                    value =
                        normalizeForItem(
                            value,
                            state.Shared,
                            item
                        )

                    state.Values[key] = value
                    box.Text = formatValue(value)

                    local disabled =
                        item
                        and item.Disabled == true

                    box.TextEditable = not disabled
                    box.Active = not disabled
                    box.TextColor3 =
                        disabled
                        and theme.MutedText
                        or theme.Text
                    box.BackgroundTransparency =
                        disabled
                        and 0.48
                        or 0
                end

                local function clearList()
                    itemBoxes = {}

                    for _, child in ipairs(
                        list:GetChildren()
                    ) do
                        if child:IsA("Frame") then
                            child:Destroy()
                        end
                    end
                end

                local function rebuildList()
                    clearList()

                    if #state.Items == 0 then
                        local empty = new("Frame", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, 42),
                            ZIndex = 18,
                        }, list)

                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Size = UDim2.fromScale(1, 1),
                            Font = Enum.Font.Gotham,
                            Text =
                                tostring(
                                    options.EmptyText
                                    or "No items"
                                ),
                            TextSize = 10,
                            TextColor3 = theme.MutedText,
                            TextWrapped = true,
                            ZIndex = 19,
                        }, empty)

                        syncRowHeight()
                        return
                    end

                    for index, item in ipairs(state.Items) do
                        local key = item.Key

                        local line = new("Frame", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, 42),
                            LayoutOrder = index,
                            ZIndex = 18,
                        }, list)

                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Position = UDim2.fromOffset(0, 1),
                            Size = UDim2.new(1, -158, 0, 19),
                            Font = Enum.Font.GothamMedium,
                            Text = item.Text,
                            TextSize = 10,
                            TextColor3 =
                                item.Disabled
                                and theme.MutedText
                                or theme.Text,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            ZIndex = 19,
                        }, line)

                        if item.SubText ~= "" then
                            new("TextLabel", {
                                BackgroundTransparency = 1,
                                Position = UDim2.fromOffset(0, 20),
                                Size = UDim2.new(1, -158, 0, 16),
                                Font = Enum.Font.Gotham,
                                Text = item.SubText,
                                TextSize = 9,
                                TextColor3 = theme.MutedText,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                ZIndex = 19,
                            }, line)
                        end

                        if item.Max ~= nil then
                            new("TextLabel", {
                                BackgroundTransparency = 1,
                                AnchorPoint = Vector2.new(1, 0.5),
                                Position = UDim2.new(1, -102, 0.5, 0),
                                Size = UDim2.fromOffset(52, 20),
                                Font = Enum.Font.Gotham,
                                Text =
                                    item.Max == math.huge
                                    and "max ∞"
                                    or (
                                        "max "
                                        .. trimNumberText(
                                            formatNumber(
                                                item.Max,
                                                1
                                            )
                                        )
                                    ),
                                TextSize = 9,
                                TextColor3 = theme.MutedText,
                                TextXAlignment = Enum.TextXAlignment.Right,
                                ZIndex = 19,
                            }, line)
                        end

                        local box = new("TextBox", {
                            BackgroundColor3 = theme.Surface2,
                            BorderSizePixel = 0,
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, 0, 0.5, 0),
                            Size = UDim2.fromOffset(94, 30),
                            Font = Enum.Font.GothamMedium,
                            Text = "",
                            PlaceholderText =
                                formatValue(state.Shared),
                            TextSize = 10,
                            TextColor3 = theme.Text,
                            PlaceholderColor3 = theme.MutedText,
                            ClearTextOnFocus = false,
                            ZIndex = 19,
                        }, line)

                        corner(box, 7)
                        itemBoxes[key] = box
                        renderItemBox(key, box)

                        window:_connect(
                            box.FocusLost,
                            function()
                                local liveItem =
                                    findItem(key)

                                if liveItem
                                    and liveItem.Disabled
                                then
                                    renderItemBox(
                                        key,
                                        box
                                    )
                                    return
                                end

                                state.Values[key] =
                                    normalizeForItem(
                                        box.Text,
                                        state.Values[key]
                                            or state.Shared,
                                        liveItem
                                    )

                                renderItemBox(key, box)
                                emit(false)
                            end
                        )
                    end

                    syncRowHeight()
                end

                local function render()
                    clampState()

                    sharedBox.Text =
                        formatValue(state.Shared)

                    local _, dynamicMax =
                        getSharedBounds()

                    if dynamicMax ~= nil then
                        sharedBox.PlaceholderText =
                            dynamicMax == math.huge
                            and "max ∞"
                            or (
                                "max "
                                .. trimNumberText(
                                    formatNumber(
                                        dynamicMax,
                                        1
                                    )
                                )
                            )
                    else
                        sharedBox.PlaceholderText =
                            tostring(
                                options.Placeholder
                                or "Shared value"
                            )
                    end

                    lockButton.Text =
                        state.Locked
                        and "LOCKED"
                        or "CUSTOM"

                    lockButton.BackgroundColor3 =
                        state.Locked
                        and theme.AccentSoft
                        or theme.Surface3

                    lockButton.TextColor3 =
                        state.Locked
                        and theme.Text
                        or theme.Warning

                    for key, box in pairs(itemBoxes) do
                        renderItemBox(key, box)
                    end

                    syncRowHeight()
                end

                function object:SetLocked(locked, silent)
                    state.Locked = locked == true
                    render()
                    emit(silent)
                    return self
                end

                function object:IsLocked()
                    return state.Locked
                end

                function object:SetSharedValue(value, silent)
                    state.Shared =
                        normalizeShared(
                            value,
                            state.Shared
                        )

                    render()
                    emit(silent)
                    return self
                end

                function object:SetItemValue(key, value, silent)
                    key = tostring(key or "")

                    if key == "" then
                        return self
                    end

                    local item = findItem(key)

                    if item
                        and item.Disabled
                    then
                        return self
                    end

                    state.Values[key] =
                        normalizeForItem(
                            value,
                            state.Shared,
                            item
                        )

                    render()
                    emit(silent)
                    return self
                end

                function object:GetItemValue(key)
                    key = tostring(key or "")

                    if state.Locked then
                        return state.Shared
                    end

                    local item = findItem(key)

                    return normalizeForItem(
                        state.Values[key]
                            or state.Shared,
                        state.Shared,
                        item
                    )
                end

                function object:SetItems(items, silent)
                    state.Items = copyItems(items)
                    clampState()
                    rebuildList()
                    render()
                    emit(silent)
                    return self
                end

                function object:Refresh()
                    -- Provider metadata may change live (xN, SoldOut, selected
                    -- item set). Refresh also clamps old config values to the
                    -- newest per-item maximum.
                    return self:SetItems(
                        readItems(),
                        false
                    )
                end

                function object:SetValues(values, silent)
                    state.Values = copyMap(values)
                    clampState()
                    render()
                    emit(silent)
                    return self
                end

                function object:GetValues()
                    return copyMap(state.Values)
                end

                function object:SetValue(value, silent)
                    if type(value) == "table" then
                        if value.Locked ~= nil then
                            state.Locked =
                                value.Locked == true
                        end

                        if value.Shared ~= nil then
                            state.Shared =
                                normalizeBase(
                                    value.Shared,
                                    state.Shared
                                )
                        elseif value.Default ~= nil then
                            state.Shared =
                                normalizeBase(
                                    value.Default,
                                    state.Shared
                                )
                        end

                        if value.Values ~= nil then
                            state.Values =
                                copyMap(value.Values)
                        end
                    else
                        state.Shared =
                            normalizeBase(
                                value,
                                state.Shared
                            )
                    end

                    clampState()
                    render()
                    emit(silent)
                    return self
                end

                window:_connect(
                    sharedBox.FocusLost,
                    function()
                        object:SetSharedValue(
                            sharedBox.Text
                        )
                    end
                )

                window:_connect(
                    lockButton.MouseButton1Click,
                    function()
                        object:SetLocked(
                            not state.Locked
                        )
                    end
                )

                window:_connect(
                    listLayout:GetPropertyChangedSignal(
                        "AbsoluteContentSize"
                    ),
                    syncRowHeight
                )

                rebuildList()
                render()

                object.Instance = row
                object.Label = label
                object.SharedBox = sharedBox
                object.LockButton = lockButton
                object.List = list

                return window:_maybeRegisterConfig(
                    object,
                    options
                )
            end

            section.AddPerItemNumber = section.AddNumberMap
            section.AddNumberList = section.AddNumberMap

            function section:AddSelectMap(options)
                options = options or {}
                local multi = options.Multi == true or options.MultiSelect == true
                local emptyText = tostring(options.EmptyText or options.Placeholder or "Select...")
                local itemControlWidth = tonumber(options.ItemControlWidth) or (multi and 156 or 126)
                local maxLabels = tonumber(options.MaxLabels) or 1
                local showLockButton =
                    options.ShowLockButton ~= false
                    and options.LockButton ~= false
                    and options.LockControl ~= false

                local function copyArray(values)
                    local out = {}
                    for _, value in ipairs(values or {}) do
                        out[#out + 1] = value
                    end
                    return out
                end

                local function copyItems(items)
                    local out = {}
                    local seen = {}
                    for _, item in ipairs(items or {}) do
                        local key
                        local text
                        if type(item) == "table" then
                            key = item.Key or item.Id or item.Value or item.Name or item.Text or item.Label
                            text = item.Text or item.Label or item.Name or key
                        else
                            key = item
                            text = item
                        end

                        key = tostring(key or "")
                        text = tostring(text or key)
                        if key ~= "" and not seen[key] then
                            seen[key] = true
                            out[#out + 1] = {
                                Key = key,
                                Text = text,
                            }
                        end
                    end
                    return out
                end

                local function readItems()
                    if type(options.Items) == "function" then
                        local ok, result = pcall(options.Items)
                        return copyItems(ok and result or {})
                    elseif type(options.Provider) == "function" then
                        local ok, result = pcall(options.Provider)
                        return copyItems(ok and result or {})
                    end
                    return copyItems(options.Items or {})
                end

                local function readChoices()
                    local values
                    if type(options.Choices) == "function" then
                        local ok, result = pcall(options.Choices)
                        values = ok and result or {}
                    elseif type(options.Values) == "function" then
                        local ok, result = pcall(options.Values)
                        values = ok and result or {}
                    else
                        values = options.Choices or options.Values or options.Options or {}
                    end

                    local out = {}
                    local seen = {}
                    for _, value in ipairs(values or {}) do
                        local text = tostring(value or "")
                        if text ~= "" and not seen[text] then
                            seen[text] = true
                            out[#out + 1] = text
                        end
                    end
                    return out
                end

                local function choiceSet()
                    local set = {}
                    for _, choice in ipairs(readChoices()) do
                        set[choice] = true
                    end
                    return set
                end

                local function normalizeMulti(values)
                    if type(values) ~= "table" then
                        values = values == nil and {} or {values}
                    end

                    local allowed = choiceSet()
                    local out = {}
                    local seen = {}
                    for _, value in ipairs(values) do
                        local text = tostring(value or "")
                        if text ~= "" and allowed[text] and not seen[text] then
                            seen[text] = true
                            out[#out + 1] = text
                        end
                    end
                    return out
                end

                local function normalizeSingle(value, fallback)
                    local text = tostring(value or "")
                    local allowed = choiceSet()

                    if text ~= "" and allowed[text] then
                        return text
                    end

                    local fallbackText = tostring(fallback or "")
                    if fallbackText ~= "" and allowed[fallbackText] then
                        return fallbackText
                    end

                    local choices = readChoices()
                    return choices[1] or ""
                end

                local function normalizeValue(value, fallback)
                    if multi then
                        return normalizeMulti(value)
                    end
                    return normalizeSingle(value, fallback)
                end

                local function copyValue(value)
                    if multi then
                        return copyArray(value)
                    end
                    return tostring(value or "")
                end

                local function copyMap(values, fallback)
                    local out = {}
                    for key, value in pairs(values or {}) do
                        out[tostring(key)] = normalizeValue(value, fallback)
                    end
                    return out
                end

                local defaultShared = options.Shared
                    or options.Default
                    or options.Value
                    or (multi and {} or nil)

                local state = {
                    Locked = options.Locked ~= false,
                    Shared = normalizeValue(defaultShared),
                    Values = {},
                    Items = readItems(),
                }
                state.Values = copyMap(options.ItemValues or options.DefaultValues or {}, state.Shared)

                local function copyState()
                    return {
                        Locked = state.Locked,
                        Shared = copyValue(state.Shared),
                        Values = copyMap(state.Values, state.Shared),
                        Items = copyItems(state.Items),
                    }
                end

                local object = makeValueObject(copyState(), options.Callback)
                local row = controlFrame(68)
                local itemButtons = {}
                local popup
                local selectApi = {}

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.Gotham,
                    Text = string.upper(tostring(options.Text or options.Name or "Select Map")),
                    TextSize = 10,
                    TextColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local sharedButton = new("TextButton", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 22),
                    Size = showLockButton
                        and UDim2.new(1, -98, 0, 36)
                        or UDim2.new(1, 0, 0, 36),
                    Font = Enum.Font.GothamMedium,
                    Text = "",
                    TextSize = 11,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)
                corner(sharedButton, 8)
                padding(sharedButton, 11, 28, 0, 0)

                local sharedArrow = createImageIcon(
                    row,
                    (
                        KiraUI.ResolveIcon(options.ArrowIcon)
                        and options.ArrowIcon
                        or "chevron-down"
                    ),
                    {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(
                            1,
                            showLockButton and -110 or -10,
                            0,
                            40
                        ),
                        Size = UDim2.fromOffset(16, 16),
                        ImageColor3 = theme.MutedText,
                        ZIndex = 18,
                    }
                )

                local lockButton = new("TextButton", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0),
                    Position = UDim2.new(1, 0, 0, 22),
                    Size = UDim2.fromOffset(88, 36),
                    Font = Enum.Font.GothamBold,
                    Text = "",
                    TextSize = 10,
                    TextColor3 = theme.Text,
                    AutoButtonColor = false,
                    Visible = showLockButton,
                    ZIndex = 17,
                }, row)
                corner(lockButton, 8)

                local list = new("ScrollingFrame", {
                    Name = "SelectMapItems",
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 66),
                    Size = UDim2.new(1, 0, 0, 0),
                    CanvasSize = UDim2.fromOffset(0, 0),
                    ScrollBarThickness = 2,
                    ScrollBarImageColor3 = theme.Border,
                    ScrollBarImageTransparency = 0.1,
                    Visible = false,
                    ZIndex = 17,
                }, row)
                corner(list, 10)
                stroke(list, theme.Border, 0.35, 1)
                padding(list, 6, 6, 6, 6)

                local listLayout = new("UIListLayout", {
                    Padding = UDim.new(0, 6),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }, list)

                local function formatDisplay(value)
                    if multi then
                        value = normalizeMulti(value)
                        if #value == 0 then
                            return emptyText
                        elseif #value <= maxLabels then
                            return table.concat(value, ", ")
                        end
                        return tostring(#value) .. " selected"
                    end

                    value = normalizeSingle(value, state.Shared)
                    return value ~= "" and value or emptyText
                end

                local function valueForKey(key)
                    local value = state.Values[key]
                    if value == nil then
                        value = state.Shared
                    end
                    return normalizeValue(value, state.Shared)
                end

                local function renderButton(button, value)
                    button.Text = "  " .. formatDisplay(value)
                    if multi and #normalizeMulti(value) == 0 then
                        button.TextColor3 = theme.MutedText
                    else
                        button.TextColor3 = theme.Text
                    end
                end

                local function emit(silent)
                    object.Value = copyState()
                    if not silent then
                        object:_emit(copyState())
                    end
                end

                local function closePopup()
                    if popup then
                        popup:Destroy()
                        popup = nil
                    end
                    dismissLayer.Visible = false
                    sharedArrow.Rotation = 0
                    if window._openDropdown == selectApi then
                        window._openDropdown = nil
                    end
                end

                function selectApi:Close()
                    closePopup()
                end

                local function openPopup(trigger, currentValue, applyValue)
                    window:_closeDropdown()
                    dismissLayer.Visible = true
                    sharedArrow.Rotation = trigger == sharedButton and 180 or 0

                    local choices = readChoices()
                    local itemHeight = 30
                    local controlsHeight = multi and 30 or 0
                    local maxVisibleItems = tonumber(options.MaxVisibleChoices) or tonumber(options.MaxVisibleItems) or 7
                    local contentHeight = (#choices * itemHeight) + controlsHeight + 8
                    local popupHeight = math.min(
                        math.max(itemHeight, contentHeight),
                        (maxVisibleItems * itemHeight) + controlsHeight + 8
                    )
                    local desiredHeight = popupHeight
                    local minWidth = tonumber(options.MinPopupWidth) or (multi and 220 or 160)
                    local x, y, popupWidth
                    x, y, popupWidth, popupHeight = menuGeometry(trigger, minWidth, desiredHeight)

                    popup = new("ScrollingFrame", {
                        Name = "SelectMapPopup",
                        BackgroundColor3 = theme.Surface3,
                        BackgroundTransparency = popupGlass,
                        BorderSizePixel = 0,
                        Position = UDim2.fromOffset(x, y),
                        Size = UDim2.fromOffset(popupWidth, popupHeight),
                        CanvasSize = UDim2.fromOffset(0, math.max(0, contentHeight)),
                        ScrollBarThickness = 2,
                        ScrollBarImageColor3 = theme.Border,
                        ScrollBarImageTransparency = 0.1,
                        ZIndex = 910,
                    }, portal)
                    bindMenuPlacement(popup, trigger, minWidth, desiredHeight)
                    corner(popup, 10)
                    stroke(popup, theme.Border, 0.18, 1)
                    padding(popup, 4, 4, 4, 4)

                    new("UIListLayout", {
                        Padding = UDim.new(0, 0),
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }, popup)

                    if multi then
                        local selected = normalizeMulti(currentValue)
                        local selectedSet = {}
                        for _, value in ipairs(selected) do
                            selectedSet[value] = true
                        end

                        local buttons = {}

                        local function selectedArray()
                            local out = {}
                            for _, choice in ipairs(choices) do
                                if selectedSet[choice] then
                                    out[#out + 1] = choice
                                end
                            end
                            return out
                        end

                        local function renderItems()
                            for choice, item in pairs(buttons) do
                                local active = selectedSet[choice] == true
                                item(active)
                            end
                        end

                        local controlsRow = new("Frame", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, controlsHeight),
                            ZIndex = 911,
                        }, popup)

                        local function actionButton(text, xScale, widthScale, callback)
                            local button = new("TextButton", {
                                BackgroundColor3 = theme.Surface2,
                                BorderSizePixel = 0,
                                Position = UDim2.new(xScale, 2, 0, 2),
                                Size = UDim2.new(widthScale, -4, 1, -6),
                                Font = Enum.Font.GothamMedium,
                                Text = text,
                                TextSize = 10,
                                TextColor3 = theme.Text,
                                AutoButtonColor = false,
                                ZIndex = 912,
                            }, controlsRow)
                            corner(button, 7)
                            window:_connect(button.MouseButton1Click, callback)
                        end

                        actionButton("All", 0, 0.33, function()
                            for _, choice in ipairs(choices) do
                                selectedSet[choice] = true
                            end
                            applyValue(selectedArray())
                            renderItems()
                        end)
                        actionButton("Clear", 0.33, 0.34, function()
                            selectedSet = {}
                            applyValue({})
                            renderItems()
                        end)
                        actionButton("Done", 0.67, 0.33, closePopup)

                        for _, choice in ipairs(choices) do
                            local item, paint = createChoiceRow(popup, theme, choice, itemHeight, true, selectedSet[choice])
                            buttons[choice] = paint

                            window:_connect(item.MouseButton1Click, function()
                                selectedSet[choice] = not selectedSet[choice] or nil
                                applyValue(selectedArray())
                                renderItems()
                            end)
                        end

                        renderItems()
                    elseif #choices == 0 then
                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, itemHeight),
                            Font = Enum.Font.Gotham,
                            Text = tostring(options.EmptyChoicesText or "No options"),
                            TextSize = 10,
                            TextColor3 = theme.MutedText,
                            ZIndex = 911,
                        }, popup)
                    else
                        for _, choice in ipairs(choices) do
                            local item = createChoiceRow(popup, theme, choice, itemHeight, false, choice == currentValue)

                            window:_connect(item.MouseButton1Click, function()
                                applyValue(choice)
                                closePopup()
                            end)
                        end
                    end

                    window._openDropdown = selectApi
                end

                local function syncRowHeight()
                    local itemHeight = 36
                    local maxVisibleItems = tonumber(options.MaxVisibleItems) or 5
                    local listHeight = state.Locked and 0 or math.min(
                        math.max(1, #state.Items) * (itemHeight + 6) + 6,
                        (maxVisibleItems * (itemHeight + 6)) + 6
                    )

                    list.Visible = not state.Locked
                    list.Size = UDim2.new(1, 0, 0, listHeight)
                    row.Size = UDim2.new(1, 0, 0, state.Locked and 68 or (72 + listHeight))
                    list.CanvasSize = UDim2.fromOffset(0, math.max(0, listLayout.AbsoluteContentSize.Y + 12))
                end

                local function clearList()
                    itemButtons = {}
                    for _, child in ipairs(list:GetChildren()) do
                        if child:IsA("Frame") then
                            child:Destroy()
                        end
                    end
                end

                local function render()
                    renderButton(sharedButton, state.Shared)
                    lockButton.Visible = showLockButton
                    lockButton.Text = state.Locked and "LOCKED" or "CUSTOM"
                    lockButton.BackgroundColor3 = state.Locked and theme.AccentSoft or theme.Surface3
                    lockButton.TextColor3 = state.Locked and theme.Text or theme.Warning
                    for key, button in pairs(itemButtons) do
                        renderButton(button, valueForKey(key))
                    end
                    syncRowHeight()
                end

                local function rebuildList()
                    clearList()

                    if #state.Items == 0 then
                        local empty = new("Frame", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, 36),
                            ZIndex = 18,
                        }, list)
                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Size = UDim2.fromScale(1, 1),
                            Font = Enum.Font.Gotham,
                            Text = tostring(options.EmptyItemsText or "No items"),
                            TextSize = 10,
                            TextColor3 = theme.MutedText,
                            ZIndex = 19,
                        }, empty)
                        syncRowHeight()
                        return
                    end

                    for index, item in ipairs(state.Items) do
                        local key = item.Key
                        local line = new("Frame", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, 36),
                            LayoutOrder = index,
                            ZIndex = 18,
                        }, list)

                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Position = UDim2.fromOffset(0, 0),
                            Size = UDim2.new(1, -(itemControlWidth + 12), 1, 0),
                            Font = Enum.Font.GothamMedium,
                            Text = item.Text,
                            TextSize = 10,
                            TextColor3 = theme.Text,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            ZIndex = 19,
                        }, line)

                        local button = new("TextButton", {
                            BackgroundColor3 = theme.Surface2,
                            BorderSizePixel = 0,
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, 0, 0.5, 0),
                            Size = UDim2.fromOffset(itemControlWidth, 30),
                            Font = Enum.Font.GothamMedium,
                            Text = "",
                            TextSize = 10,
                            TextColor3 = theme.Text,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            AutoButtonColor = false,
                            ZIndex = 19,
                        }, line)
                        corner(button, 7)
                        padding(button, 8, 8, 0, 0)
                        itemButtons[key] = button

                        window:_connect(button.MouseButton1Click, function()
                            openPopup(button, valueForKey(key), function(value)
                                state.Values[key] = normalizeValue(value, state.Shared)
                                render()
                                emit(false)
                            end)
                        end)
                    end

                    render()
                end

                function object:SetLocked(locked, silent)
                    state.Locked = locked == true
                    render()
                    emit(silent)
                    return self
                end

                function object:IsLocked()
                    return state.Locked
                end

                function object:SetSharedValue(value, silent)
                    state.Shared = normalizeValue(value, state.Shared)
                    render()
                    emit(silent)
                    return self
                end

                function object:SetItemValue(key, value, silent)
                    key = tostring(key or "")
                    if key == "" then
                        return self
                    end
                    state.Values[key] = normalizeValue(value, state.Shared)
                    render()
                    emit(silent)
                    return self
                end

                function object:GetItemValue(key)
                    key = tostring(key or "")
                    if state.Locked then
                        return copyValue(state.Shared)
                    end
                    return copyValue(valueForKey(key))
                end

                function object:SetItems(items, silent)
                    state.Items = copyItems(items)
                    rebuildList()
                    render()
                    emit(silent)
                    return self
                end

                function object:Refresh()
                    return self:SetItems(readItems())
                end

                function object:SetValues(values, silent)
                    state.Values = copyMap(values, state.Shared)
                    render()
                    emit(silent)
                    return self
                end

                function object:GetValues()
                    return copyMap(state.Values, state.Shared)
                end

                function object:SetValue(value, silent)
                    if type(value) == "table" then
                        if value.Locked ~= nil then
                            state.Locked = value.Locked == true
                        end
                        if value.Shared ~= nil then
                            state.Shared = normalizeValue(value.Shared, state.Shared)
                        elseif value.Default ~= nil then
                            state.Shared = normalizeValue(value.Default, state.Shared)
                        end
                        if value.Values ~= nil then
                            state.Values = copyMap(value.Values, state.Shared)
                        elseif value.ItemValues ~= nil then
                            state.Values = copyMap(value.ItemValues, state.Shared)
                        end
                        if value.Items ~= nil then
                            state.Items = copyItems(value.Items)
                            rebuildList()
                        end
                    else
                        state.Shared = normalizeValue(value, state.Shared)
                    end
                    render()
                    emit(silent)
                    return self
                end

                window:_connect(sharedButton.MouseButton1Click, function()
                    openPopup(sharedButton, state.Shared, function(value)
                        state.Shared = normalizeValue(value, state.Shared)
                        render()
                        emit(false)
                    end)
                end)

                if showLockButton then
                    window:_connect(lockButton.MouseButton1Click, function()
                        object:SetLocked(not state.Locked)
                    end)
                end

                window:_connect(listLayout:GetPropertyChangedSignal("AbsoluteContentSize"), syncRowHeight)

                rebuildList()
                render()
                object.Instance = row
                object.Label = label
                object.SharedButton = sharedButton
                object.LockButton = lockButton
                object.List = list
                return window:_maybeRegisterConfig(object, options)
            end

            function section:AddMultiSelectMap(options)
                local nextOptions = {}

                for key, value in pairs(options or {}) do
                    nextOptions[key] = value
                end

                nextOptions.Multi = true
                return self:AddSelectMap(nextOptions)
            end

            section.AddChoiceMap = section.AddSelectMap
            section.AddDropdownMap = section.AddSelectMap

            function section:AddDropdown(options)
                options = options or {}
                local default = tostring(options.Default or "")
                local object = makeValueObject(default, options.Callback)
                local row = controlFrame(62)

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.Gotham,
                    Text = string.upper(tostring(options.Text or options.Name or "Dropdown")),
                    TextSize = 11,
                    TextColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local trigger = new("TextButton", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 22),
                    Size = UDim2.new(1, 0, 0, 36),
                    Font = Enum.Font.GothamMedium,
                    Text = "",
                    TextSize = 11,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)
                corner(trigger, 8)
                local triggerStroke = outline(trigger, theme.Border, 0.4)
                padding(trigger, 11, 36, 0, 0)

                local arrow = createImageIcon(
                    row,
                    (
                        KiraUI.ResolveIcon(options.ArrowIcon)
                        and options.ArrowIcon
                        or "chevron-down"
                    ),
                    {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -11, 0, 40),
                        Size = UDim2.fromOffset(16, 16),
                        ImageColor3 = theme.MutedText,
                        ZIndex = 18,
                    }
                )

                local dropdownApi = {}
                local popup
                local currentOptions = {}

                window:_connect(trigger.MouseEnter, function()
                    triggerStroke.Color = theme.Accent:Lerp(theme.Text, 0.18)
                    triggerStroke.Transparency = 0.22
                end)
                window:_connect(trigger.MouseLeave, function()
                    triggerStroke.Color = theme.Border
                    triggerStroke.Transparency = 0.4
                end)

                local function getOptions()
                    local values
                    if type(options.Values) == "function" then
                        local ok, result = pcall(options.Values)
                        values = ok and result or {}
                    elseif type(options.Provider) == "function" then
                        local ok, result = pcall(options.Provider)
                        values = ok and result or {}
                    else
                        values = options.Values or options.Options or {}
                    end
                    local out = {}
                    for _, value in ipairs(values or {}) do
                        table.insert(out, tostring(value))
                    end
                    currentOptions = out
                    return out
                end

                local function renderTrigger()
                    trigger.Text = object.Value ~= "" and object.Value or tostring(options.Placeholder or "Select...")
                end

                local function close()
                    if popup then
                        popup:Destroy()
                        popup = nil
                    end
                    dismissLayer.Visible = false
                    arrow.Rotation = 0
                    if window._openDropdown == dropdownApi then
                        window._openDropdown = nil
                    end
                end

                function dropdownApi:Close()
                    close()
                end

                function object:SetValue(value, silent)
                    value = tostring(value or "")
                    if self.Value == value then
                        renderTrigger()
                        return self
                    end
                    self.Value = value
                    renderTrigger()
                    if not silent then
                        self:_emit(value)
                    end
                    return self
                end

                function object:SetValues(values)
                    options.Values = values or {}
                    options.Provider = nil
                    return self
                end

                function object:Refresh()
                    getOptions()
                    return self
                end

                local function open()
                    window:_closeDropdown()
                    dismissLayer.Visible = true
                    arrow.Rotation = 180

                    local values = getOptions()
                    local itemHeight = 30
                    local maxVisibleItems = options.MaxVisibleItems or 6
                    local popupHeight = math.min(math.max(1, #values) * itemHeight + 8, maxVisibleItems * itemHeight + 8)
                    local desiredHeight = popupHeight
                    local minWidth = tonumber(options.MinPopupWidth) or 180
                    local x, y, popupWidth
                    x, y, popupWidth, popupHeight = menuGeometry(trigger, minWidth, desiredHeight)

                    popup = new("ScrollingFrame", {
                        Name = "DropdownPopup",
                        BackgroundColor3 = theme.Surface3,
                        BackgroundTransparency = popupGlass,
                        BorderSizePixel = 0,
                        Position = UDim2.fromOffset(x, y),
                        Size = UDim2.fromOffset(popupWidth, popupHeight),
                        CanvasSize = UDim2.fromOffset(0, math.max(0, #values * itemHeight + 8)),
                        ScrollBarThickness = 2,
                        ScrollBarImageColor3 = theme.Border,
                        ScrollBarImageTransparency = 0.1,
                        ZIndex = 910,
                    }, portal)
                    bindMenuPlacement(popup, trigger, minWidth, desiredHeight)
                    corner(popup, 10)
                    stroke(popup, theme.Border, 0.18, 1)
                    padding(popup, 4, 4, 4, 4)

                    local list = new("UIListLayout", {
                        Padding = UDim.new(0, 0),
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }, popup)

                    if #values == 0 then
                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, itemHeight),
                            Font = Enum.Font.Gotham,
                            Text = tostring(options.EmptyText or "No options"),
                            TextSize = 10,
                            TextColor3 = theme.MutedText,
                            ZIndex = 911,
                        }, popup)
                    else
                        for _, value in ipairs(values) do
                            local item = createChoiceRow(popup, theme, value, itemHeight, false, value == object.Value)

                            window:_connect(item.MouseButton1Click, function()
                                object:SetValue(value)
                                close()
                            end)
                        end
                    end

                    window._openDropdown = dropdownApi
                end

                window:_connect(trigger.MouseButton1Click, function()
                    if window._openDropdown == dropdownApi then
                        close()
                    else
                        open()
                    end
                end)

                renderTrigger()
                object.Instance = row
                object.Trigger = trigger
                object.Close = close
                return window:_maybeRegisterConfig(object, options)
            end

            function section:AddMultiSelect(options)
                options = options or {}

                local function copyArray(values)
                    local out = {}
                    for _, value in ipairs(values or {}) do
                        out[#out + 1] = value
                    end
                    return out
                end

                local selected = normalizeSelectedValues(options.Default or options.Value)
                local object = makeValueObject(copyArray(selected), options.Callback)
                local selectedSet = selectedLookup(selected)
                local row = controlFrame(62)

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.Gotham,
                    Text = string.upper(tostring(options.Text or options.Name or "Multi Select")),
                    TextSize = 11,
                    TextColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local trigger = new("TextButton", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 22),
                    Size = UDim2.new(1, 0, 0, 36),
                    Font = Enum.Font.GothamMedium,
                    Text = "",
                    TextSize = 11,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)
                corner(trigger, 8)
                local triggerStroke = outline(trigger, theme.Border, 0.4)
                padding(trigger, 11, 36, 0, 0)

                local arrow = createImageIcon(
                    row,
                    (
                        KiraUI.ResolveIcon(options.ArrowIcon)
                        and options.ArrowIcon
                        or "chevron-down"
                    ),
                    {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -11, 0, 40),
                        Size = UDim2.fromOffset(16, 16),
                        ImageColor3 = theme.MutedText,
                        ZIndex = 18,
                    }
                )

                local multiApi = {}
                local popup
                local itemButtons = {}
                local currentOptions = {}

                window:_connect(trigger.MouseEnter, function()
                    triggerStroke.Color = theme.Accent:Lerp(theme.Text, 0.18)
                    triggerStroke.Transparency = 0.22
                end)
                window:_connect(trigger.MouseLeave, function()
                    triggerStroke.Color = theme.Border
                    triggerStroke.Transparency = 0.4
                end)

                local function getOptions()
                    local values
                    if type(options.Values) == "function" then
                        local ok, result = pcall(options.Values)
                        values = ok and result or {}
                    elseif type(options.Provider) == "function" then
                        local ok, result = pcall(options.Provider)
                        values = ok and result or {}
                    else
                        values = options.Values or options.Options or {}
                    end

                    local out = {}
                    local seen = {}
                    for _, value in ipairs(values or {}) do
                        local text = tostring(value)
                        if text ~= "" and not seen[text] then
                            seen[text] = true
                            out[#out + 1] = text
                        end
                    end
                    currentOptions = out
                    return out
                end

                local function renderTrigger()
                    local values = object.Value or {}
                    if #values == 0 then
                        trigger.Text = tostring(options.Placeholder or "Select...")
                        trigger.TextColor3 = theme.MutedText
                        return
                    end

                    trigger.TextColor3 = theme.Text
                    local maxLabels = tonumber(options.MaxLabels) or 2
                    if #values <= maxLabels then
                        trigger.Text = table.concat(values, ", ")
                    else
                        trigger.Text = tostring(#values) .. " selected"
                    end
                end

                local function renderItems()
                    for value, item in pairs(itemButtons) do
                        local active = selectedSet[value] == true
                        item(active)
                    end
                end

                local function emit(silent)
                    renderTrigger()
                    renderItems()
                    if not silent then
                        object:_emit(copyArray(object.Value))
                    end
                end

                local function close()
                    if popup then
                        popup:Destroy()
                        popup = nil
                    end
                    itemButtons = {}
                    dismissLayer.Visible = false
                    arrow.Rotation = 0
                    if window._openDropdown == multiApi then
                        window._openDropdown = nil
                    end
                end

                function multiApi:Close()
                    close()
                end

                function object:SetValue(values, silent)
                    local nextValues = normalizeSelectedValues(values)
                    local changed = #nextValues ~= #(self.Value or {})
                    if not changed then
                        for index, value in ipairs(nextValues) do
                            if self.Value[index] ~= value then
                                changed = true
                                break
                            end
                        end
                    end
                    self.Value = nextValues
                    selectedSet = selectedLookup(nextValues)
                    emit(silent or not changed)
                    return self
                end

                function object:SetValues(values)
                    options.Values = values or {}
                    options.Provider = nil
                    return self
                end

                function object:GetValues()
                    return copyArray(self.Value)
                end

                function object:IsSelected(value)
                    return selectedSet[tostring(value or "")] == true
                end

                function object:GetSelectedSet()
                    return copySelectedLookup(selectedSet)
                end

                function object:Select(value, enabled, silent)
                    value = tostring(value or "")
                    if value == "" then
                        return self
                    end

                    local wantsEnabled = enabled ~= false
                    if selectedSet[value] == wantsEnabled then
                        emit(true)
                        return self
                    end

                    local nextValues = {}
                    for _, current in ipairs(self.Value or {}) do
                        if current ~= value then
                            nextValues[#nextValues + 1] = current
                        end
                    end
                    if wantsEnabled then
                        nextValues[#nextValues + 1] = value
                    end
                    return self:SetValue(nextValues, silent)
                end

                function object:Clear(silent)
                    return self:SetValue({}, silent)
                end

                function object:SelectAll(silent)
                    return self:SetValue(getOptions(), silent)
                end

                function object:Refresh()
                    getOptions()
                    return self
                end

                local function open()
                    window:_closeDropdown()
                    dismissLayer.Visible = true
                    arrow.Rotation = 180

                    local values = getOptions()
                    local itemHeight = 30
                    local controlsHeight = options.ShowControls == false and 0 or 30
                    local maxVisibleItems = options.MaxVisibleItems or 7
                    local contentHeight = (#values * itemHeight) + controlsHeight + 8
                    local popupHeight = math.min(math.max(itemHeight, contentHeight), (maxVisibleItems * itemHeight) + controlsHeight + 8)
                    local desiredHeight = popupHeight
                    local minWidth = tonumber(options.MinPopupWidth) or 220
                    local x, y, popupWidth
                    x, y, popupWidth, popupHeight = menuGeometry(trigger, minWidth, desiredHeight)

                    popup = new("ScrollingFrame", {
                        Name = "MultiSelectPopup",
                        BackgroundColor3 = theme.Surface3,
                        BackgroundTransparency = popupGlass,
                        BorderSizePixel = 0,
                        Position = UDim2.fromOffset(x, y),
                        Size = UDim2.fromOffset(popupWidth, popupHeight),
                        CanvasSize = UDim2.fromOffset(0, math.max(0, contentHeight)),
                        ScrollBarThickness = 2,
                        ScrollBarImageColor3 = theme.Border,
                        ScrollBarImageTransparency = 0.1,
                        ZIndex = 910,
                    }, portal)
                    bindMenuPlacement(popup, trigger, minWidth, desiredHeight)
                    corner(popup, 10)
                    stroke(popup, theme.Border, 0.18, 1)
                    padding(popup, 4, 4, 4, 4)

                    new("UIListLayout", {
                        Padding = UDim.new(0, 0),
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }, popup)

                    if controlsHeight > 0 then
                        local controlsRow = new("Frame", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, controlsHeight),
                            ZIndex = 911,
                        }, popup)

                        local function actionButton(text, xScale, widthScale, callback)
                            local button = new("TextButton", {
                                BackgroundColor3 = theme.Surface2,
                                BorderSizePixel = 0,
                                Position = UDim2.new(xScale, 2, 0, 2),
                                Size = UDim2.new(widthScale, -4, 1, -6),
                                Font = Enum.Font.GothamMedium,
                                Text = text,
                                TextSize = 10,
                                TextColor3 = theme.Text,
                                AutoButtonColor = false,
                                ZIndex = 912,
                            }, controlsRow)
                            corner(button, 7)
                            window:_connect(button.MouseButton1Click, callback)
                        end

                        actionButton("All", 0, 0.33, function()
                            object:SelectAll()
                        end)
                        actionButton("Clear", 0.33, 0.34, function()
                            object:Clear()
                        end)
                        actionButton("Done", 0.67, 0.33, close)
                    end

                    if #values == 0 then
                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Size = UDim2.new(1, 0, 0, itemHeight),
                            Font = Enum.Font.Gotham,
                            Text = tostring(options.EmptyText or "No options"),
                            TextSize = 10,
                            TextColor3 = theme.MutedText,
                            ZIndex = 911,
                        }, popup)
                    else
                        for _, value in ipairs(values) do
                            local item, paint = createChoiceRow(popup, theme, value, itemHeight, true, selectedSet[value])
                            itemButtons[value] = paint

                            window:_connect(item.MouseButton1Click, function()
                                object:Select(value, not object:IsSelected(value))
                            end)
                        end
                    end

                    renderItems()
                    window._openDropdown = multiApi
                end

                window:_connect(trigger.MouseButton1Click, function()
                    if window._openDropdown == multiApi then
                        close()
                    else
                        open()
                    end
                end)

                renderTrigger()
                object.Instance = row
                object.Trigger = trigger
                object.Close = close
                return window:_maybeRegisterConfig(object, options)
            end

            function section:AddKeybind(options)
                if type(options) == "string" then
                    options = { Text = options }
                else
                    options = options or {}
                end
                local bindWindowToggle = options.WindowToggle == true
                local default = options.Default
                if default == nil then
                    default = options.KeyCode or options.Key or options.Value
                end
                if bindWindowToggle and default == nil then
                    default = window:GetToggleKey()
                end

                local object = makeValueObject(normalizeKeyCode(default), options.Callback)
                local pressedListeners = {}
                local row = controlFrame(options.Height or 42)

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, -126, 1, 0),
                    Font = Enum.Font.GothamMedium,
                    Text = tostring(options.Text or options.Name or "Keybind"),
                    TextSize = 12,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local captureButton = new("TextButton", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(112, 30),
                    Font = Enum.Font.GothamMedium,
                    Text = "",
                    TextSize = 10,
                    TextColor3 = theme.Text,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)
                corner(captureButton, 8)

                local listening = false

                local function render()
                    if listening then
                        captureButton.Text = "Press key..."
                        captureButton.TextColor3 = theme.Warning
                    else
                        captureButton.Text = formatKeyCode(object.Value)
                        captureButton.TextColor3 = object.Value and theme.Text or theme.MutedText
                    end
                end

                local function stopCapture()
                    if window._keybindCapture == object then
                        window._keybindCapture = nil
                    end
                    listening = false
                    render()
                end

                local function startCapture()
                    window:_closeDropdown()
                    if window._keybindCapture and window._keybindCapture.StopCapture then
                        window._keybindCapture:StopCapture()
                    end
                    window._keybindCapture = object
                    listening = true
                    render()
                end

                function object:SetValue(value, silent)
                    local keyCode = normalizeKeyCode(value)
                    if self.Value == keyCode then
                        render()
                        return self
                    end

                    self.Value = keyCode
                    if bindWindowToggle then
                        window:SetToggleKey(keyCode)
                    end
                    render()

                    if not silent then
                        self:_emit(keyCode)
                    end
                    return self
                end

                function object:SetKey(keyCode, silent)
                    return self:SetValue(keyCode, silent)
                end

                function object:GetKey()
                    return self.Value
                end

                function object:StartCapture()
                    startCapture()
                    return self
                end

                function object:StopCapture()
                    stopCapture()
                    return self
                end

                function object:OnPressed(fn)
                    if type(fn) == "function" then
                        table.insert(pressedListeners, fn)
                    end
                    return self
                end

                function object:_emitPressed(input)
                    safeCall(options.Pressed, input, self.Value)
                    for _, fn in ipairs(pressedListeners) do
                        safeCall(fn, input, self.Value)
                    end
                end

                window:_connect(captureButton.MouseButton1Click, startCapture)

                window:_connect(UserInputService.InputBegan, function(input)
                    if window._destroyed then
                        return
                    end

                    if listening and window._keybindCapture == object then
                        if input.KeyCode == Enum.KeyCode.Escape then
                            stopCapture()
                        elseif input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Delete then
                            object:SetValue(nil)
                            stopCapture()
                        elseif input.KeyCode and input.KeyCode ~= Enum.KeyCode.Unknown then
                            object:SetValue(input.KeyCode)
                            stopCapture()
                        end
                        return
                    end

                    if not listening and object.Value and input.KeyCode == object.Value then
                        object:_emitPressed(input)
                    end
                end)

                if bindWindowToggle then
                    window:OnToggleKeyChanged(function(keyCode)
                        if object.Value ~= keyCode then
                            object:SetValue(keyCode, true)
                        else
                            render()
                        end
                    end)
                end

                render()
                object.Instance = row
                object.Button = captureButton
                object.Label = label
                return window:_maybeRegisterConfig(object, options)
            end


            function section:AddSegmented(options)
                options = options or {}

                local function readValues()
                    local source

                    if type(options.Values) == "function" then
                        local ok, result =
                            pcall(options.Values)

                        source =
                            ok and result or {}
                    else
                        source =
                            options.Values
                            or options.Options
                            or {}
                    end

                    local out = {}

                    for _, value in ipairs(source) do
                        out[#out + 1] =
                            tostring(value)
                    end

                    return out
                end

                local values =
                    readValues()
                local default =
                    tostring(
                        options.Default
                        or values[1]
                        or ""
                    )
                local object =
                    makeValueObject(
                        default,
                        options.Callback
                    )
                local height =
                    tonumber(options.Height)
                    or 72
                local row =
                    controlFrame(height)

                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.Gotham,
                    Text = string.upper(
                        tostring(
                            options.Text
                            or options.Name
                            or "Mode"
                        )
                    ),
                    TextSize = 10,
                    TextColor3 = theme.MutedText,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 17,
                }, row)

                local holder = new("Frame", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position = UDim2.fromOffset(0, 24),
                    Size = UDim2.new(
                        1,
                        0,
                        0,
                        math.max(36, height - 28)
                    ),
                    ZIndex = 17,
                }, row)

                corner(holder, 9)
                stroke(
                    holder,
                    theme.Border,
                    0.45,
                    1
                )
                padding(holder, 4, 4, 4, 4)

                local layout = new(
                    "UIListLayout",
                    {
                        FillDirection =
                            Enum.FillDirection.Horizontal,
                        HorizontalAlignment =
                            Enum.HorizontalAlignment.Left,
                        VerticalAlignment =
                            Enum.VerticalAlignment.Center,
                        SortOrder =
                            Enum.SortOrder.LayoutOrder,
                        Padding =
                            UDim.new(0, 4),
                    },
                    holder
                )

                local buttons = {}

                local function containsValue(value)
                    for _, candidate in ipairs(values) do
                        if candidate == value then
                            return true
                        end
                    end

                    return false
                end

                local function render()
                    for value, button in pairs(
                        buttons
                    ) do
                        local active =
                            value == object.Value

                        button.BackgroundColor3 =
                            active
                            and theme.AccentSoft
                            or theme.Surface2

                        button.TextColor3 =
                            active
                            and theme.Text
                            or theme.MutedText
                    end
                end

                local function rebuild()
                    for _, child in ipairs(
                        holder:GetChildren()
                    ) do
                        if child:IsA(
                            "TextButton"
                        ) then
                            child:Destroy()
                        end
                    end

                    buttons = {}
                    values =
                        readValues()

                    if #values == 0 then
                        object.Value = ""
                        return
                    end

                    if not containsValue(
                        object.Value
                    ) then
                        object.Value =
                            values[1]
                    end

                    local count =
                        #values
                    local gap =
                        math.max(0, count - 1) * 4
                    local offset =
                        -math.floor(
                            gap / count
                        )

                    for index, value in ipairs(
                        values
                    ) do
                        local button = new(
                            "TextButton",
                            {
                                BackgroundColor3 =
                                    theme.Surface2,
                                BorderSizePixel = 0,
                                Size =
                                    UDim2.new(
                                        1 / count,
                                        offset,
                                        1,
                                        -8
                                    ),
                                Font =
                                    Enum.Font.GothamMedium,
                                Text =
                                    tostring(value),
                                TextSize =
                                    options.TextSize
                                    or 10,
                                TextColor3 =
                                    theme.MutedText,
                                AutoButtonColor =
                                    false,
                                LayoutOrder =
                                    index,
                                ZIndex = 18,
                            },
                            holder
                        )

                        corner(button, 7)

                        buttons[value] =
                            button

                        window:_connect(
                            button.MouseButton1Click,
                            function()
                                object:SetValue(
                                    value
                                )
                            end
                        )
                    end

                    render()
                end

                function object:SetValue(
                    value,
                    silent
                )
                    value =
                        tostring(value or "")

                    if not containsValue(
                        value
                    ) then
                        return self
                    end

                    if self.Value == value then
                        render()
                        return self
                    end

                    self.Value = value
                    render()

                    if not silent then
                        self:_emit(value)
                    end

                    return self
                end

                function object:SetValues(
                    nextValues,
                    silent
                )
                    options.Values =
                        nextValues or {}
                    options.Provider = nil

                    local oldValue =
                        self.Value

                    rebuild()

                    if oldValue ~= self.Value
                        and not silent then

                        self:_emit(
                            self.Value
                        )
                    end

                    return self
                end

                function object:Refresh()
                    rebuild()
                    return self
                end

                rebuild()

                object.Instance = row
                object.Label = label
                object.Holder = holder
                object.Buttons = buttons

                attachVisibility(
                    object,
                    row,
                    height
                )

                return window
                    :_maybeRegisterConfig(
                        object,
                        options
                    )
            end

            function section:AddPlotPicker(options)
                options = options or {}

                local function normalizePoint(
                    value
                )
                    local x = 0.5
                    local y = 0.5

                    if type(value)
                        == "table" then

                        x =
                            tonumber(
                                value.X
                                or value.U
                                or value[1]
                            )
                            or x

                        y =
                            tonumber(
                                value.Y
                                or value.V
                                or value[2]
                            )
                            or y
                    end

                    return {
                        X = clamp(x, 0, 1),
                        Y = clamp(y, 0, 1),
                    }
                end

                local object =
                    makeValueObject(
                        normalizePoint(
                            options.Default
                        ),
                        options.Callback
                    )
                local height =
                    tonumber(options.Height)
                    or 300
                local row =
                    controlFrame(height)
                local aspect =
                    math.max(
                        0.1,
                        tonumber(
                            options.AspectRatio
                        )
                        or 1
                    )
                local available =
                    options.Available
                    ~= false
                local cornerLabelsVisible =
                    options.ShowCornerLabels
                    ~= false
                local unavailableText =
                    tostring(
                        options.UnavailableText
                        or "Plot Dirt unavailable"
                    )
                local markers =
                    {}
                local dragging =
                    false

                local label = new(
                    "TextLabel",
                    {
                        BackgroundTransparency =
                            1,
                        Position =
                            UDim2.fromOffset(
                                0,
                                0
                            ),
                        Size =
                            UDim2.new(
                                1,
                                -126,
                                0,
                                20
                            ),
                        Font =
                            Enum.Font.GothamMedium,
                        Text =
                            tostring(
                                options.Text
                                or options.Name
                                or "Plot position"
                            ),
                        TextSize = 11,
                        TextColor3 =
                            theme.Text,
                        TextXAlignment =
                            Enum.TextXAlignment.Left,
                        TextTruncate =
                            Enum.TextTruncate.AtEnd,
                        ZIndex = 17,
                    },
                    row
                )

                local coordinateLabel = new(
                    "TextLabel",
                    {
                        BackgroundColor3 =
                            theme.Surface3,
                        BorderSizePixel = 0,
                        AnchorPoint =
                            Vector2.new(
                                1,
                                0
                            ),
                        Position =
                            UDim2.new(
                                1,
                                0,
                                0,
                                0
                            ),
                        Size =
                            UDim2.fromOffset(
                                118,
                                22
                            ),
                        Font =
                            Enum.Font.GothamMedium,
                        Text = "",
                        TextSize = 9,
                        TextColor3 =
                            theme.MutedText,
                        ZIndex = 17,
                    },
                    row
                )

                corner(
                    coordinateLabel,
                    7
                )

                local holder = new(
                    "Frame",
                    {
                        BackgroundTransparency =
                            1,
                        BorderSizePixel = 0,
                        Position =
                            UDim2.fromOffset(
                                0,
                                28
                            ),
                        Size =
                            UDim2.new(
                                1,
                                0,
                                1,
                                -28
                            ),
                        ZIndex = 17,
                    },
                    row
                )

                local plot = new(
                    "Frame",
                    {
                        Name =
                            "PlotPickerArea",
                        BackgroundColor3 =
                            theme.Surface3,
                        BorderSizePixel = 0,
                        Active = true,
                        ClipsDescendants =
                            true,
                        ZIndex = 18,
                    },
                    holder
                )

                -- PlotPicker represents the real rectangular Dirt footprint.
                -- Keep its four corners square so the selection point does not
                -- visually collide with a rounded corner.
                stroke(
                    plot,
                    theme.Border,
                    0.18,
                    1
                )

                local gridLayer = new(
                    "Frame",
                    {
                        BackgroundTransparency =
                            1,
                        Size =
                            UDim2.fromScale(
                                1,
                                1
                            ),
                        ZIndex = 18,
                    },
                    plot
                )

                for index = 1, 4 do
                    new(
                        "Frame",
                        {
                            BackgroundColor3 =
                                theme.Border,
                            BackgroundTransparency =
                                0.72,
                            BorderSizePixel = 0,
                            Position =
                                UDim2.new(
                                    index / 5,
                                    0,
                                    0,
                                    0
                                ),
                            Size =
                                UDim2.new(
                                    0,
                                    1,
                                    1,
                                    0
                                ),
                            ZIndex = 18,
                        },
                        gridLayer
                    )

                    new(
                        "Frame",
                        {
                            BackgroundColor3 =
                                theme.Border,
                            BackgroundTransparency =
                                0.72,
                            BorderSizePixel = 0,
                            Position =
                                UDim2.new(
                                    0,
                                    0,
                                    index / 5,
                                    0
                                ),
                            Size =
                                UDim2.new(
                                    1,
                                    0,
                                    0,
                                    1
                                ),
                            ZIndex = 18,
                        },
                        gridLayer
                    )
                end

                local markerLayer = new(
                    "Frame",
                    {
                        BackgroundTransparency =
                            1,
                        Size =
                            UDim2.fromScale(
                                1,
                                1
                            ),
                        ZIndex = 19,
                    },
                    plot
                )

                local bottomLeftLabel = new(
                    "TextLabel",
                    {
                        BackgroundTransparency =
                            1,
                        AnchorPoint =
                            Vector2.new(
                                0,
                                1
                            ),
                        Position =
                            UDim2.new(
                                0,
                                7,
                                1,
                                -5
                            ),
                        Size =
                            UDim2.fromOffset(
                                98,
                                18
                            ),
                        Font =
                            Enum.Font.GothamBold,
                        Text =
                            tostring(
                                options.BottomLeftText
                                or "BOTTOM LEFT"
                            ),
                        TextSize = 8,
                        TextColor3 =
                            theme.MutedText,
                        TextXAlignment =
                            Enum.TextXAlignment.Left,
                        Visible =
                            cornerLabelsVisible,
                        ZIndex = 21,
                    },
                    plot
                )

                local topRightLabel = new(
                    "TextLabel",
                    {
                        BackgroundTransparency =
                            1,
                        AnchorPoint =
                            Vector2.new(
                                1,
                                0
                            ),
                        Position =
                            UDim2.new(
                                1,
                                -7,
                                0,
                                5
                            ),
                        Size =
                            UDim2.fromOffset(
                                98,
                                18
                            ),
                        Font =
                            Enum.Font.GothamBold,
                        Text =
                            tostring(
                                options.TopRightText
                                or "TOP RIGHT"
                            ),
                        TextSize = 8,
                        TextColor3 =
                            theme.MutedText,
                        TextXAlignment =
                            Enum.TextXAlignment.Right,
                        Visible =
                            cornerLabelsVisible,
                        ZIndex = 21,
                    },
                    plot
                )

                local point = new(
                    "Frame",
                    {
                        Name =
                            "SelectedPoint",
                        BackgroundColor3 =
                            theme.Accent,
                        BorderSizePixel = 0,
                        AnchorPoint =
                            Vector2.new(
                                0.5,
                                0.5
                            ),
                        Size =
                            UDim2.fromOffset(
                                16,
                                16
                            ),
                        ZIndex = 24,
                    },
                    plot
                )

                corner(point, 20)
                stroke(
                    point,
                    theme.Text,
                    0.08,
                    2
                )

                local center = new(
                    "Frame",
                    {
                        BackgroundColor3 =
                            theme.Text,
                        BorderSizePixel = 0,
                        AnchorPoint =
                            Vector2.new(
                                0.5,
                                0.5
                            ),
                        Position =
                            UDim2.fromScale(
                                0.5,
                                0.5
                            ),
                        Size =
                            UDim2.fromOffset(
                                4,
                                4
                            ),
                        ZIndex = 25,
                    },
                    point
                )

                corner(center, 8)

                local unavailable = new(
                    "TextLabel",
                    {
                        BackgroundColor3 =
                            theme.Surface2,
                        BackgroundTransparency =
                            0.10,
                        BorderSizePixel = 0,
                        Size =
                            UDim2.fromScale(
                                1,
                                1
                            ),
                        Font =
                            Enum.Font.GothamMedium,
                        Text =
                            unavailableText,
                        TextWrapped = true,
                        TextSize = 10,
                        TextColor3 =
                            theme.Warning,
                        Visible =
                            not available,
                        ZIndex = 30,
                    },
                    plot
                )

                local function renderPoint()
                    local value =
                        object.Value

                    -- Keep the point center exactly under the selected
                    -- normalized coordinate. No visual inset is applied,
                    -- so mouse position and point position stay 1:1.
                    point.Position =
                        UDim2.new(
                            value.X,
                            0,
                            1 - value.Y,
                            0
                        )

                    coordinateLabel.Text =
                        string.format(
                            "X %.3f  Y %.3f",
                            value.X,
                            value.Y
                        )
                end

                local function markerColor(
                    marker
                )
                    local tone =
                        string.lower(
                            tostring(
                                marker.Tone
                                or ""
                            )
                        )

                    if tone == "danger"
                        or tone == "dead" then

                        return theme.Danger
                    elseif tone
                        == "warning" then

                        return theme.Warning
                    elseif tone
                        == "success" then

                        return theme.Success
                    end

                    if typeof(
                        marker.Color
                    ) == "Color3" then

                        return marker.Color
                    end

                    return theme.MutedText
                end

                local function renderMarkers()
                    for _, child in ipairs(
                        markerLayer
                            :GetChildren()
                    ) do
                        child:Destroy()
                    end

                    for index, marker in ipairs(
                        markers
                    ) do
                        local x =
                            clamp(
                                tonumber(
                                    marker.X
                                    or marker.U
                                    or marker[1]
                                )
                                or 0.5,
                                0,
                                1
                            )
                        local y =
                            clamp(
                                tonumber(
                                    marker.Y
                                    or marker.V
                                    or marker[2]
                                )
                                or 0.5,
                                0,
                                1
                            )
                        local dot = new(
                            "Frame",
                            {
                                Name =
                                    "Marker_"
                                    .. tostring(
                                        index
                                    ),
                                BackgroundColor3 =
                                    markerColor(
                                        marker
                                    ),
                                BorderSizePixel =
                                    0,
                                AnchorPoint =
                                    Vector2.new(
                                        0.5,
                                        0.5
                                    ),
                                Position =
                                    UDim2.new(
                                        x,
                                        0,
                                        1 - y,
                                        0
                                    ),
                                Size =
                                    UDim2.fromOffset(
                                        tonumber(
                                            marker.Size
                                        )
                                        or 7,
                                        tonumber(
                                            marker.Size
                                        )
                                        or 7
                                    ),
                                ZIndex = 20,
                            },
                            markerLayer
                        )

                        corner(dot, 12)

                        if marker.Text
                            and tostring(
                                marker.Text
                            ) ~= "" then

                            local tag = new(
                                "TextLabel",
                                {
                                    BackgroundColor3 =
                                        theme.Surface2,
                                    BackgroundTransparency =
                                        0.12,
                                    BorderSizePixel =
                                        0,
                                    AnchorPoint =
                                        Vector2.new(
                                            0.5,
                                            1
                                        ),
                                    Position =
                                        UDim2.new(
                                            0.5,
                                            0,
                                            0,
                                            -3
                                        ),
                                    Size =
                                        UDim2.fromOffset(
                                            54,
                                            15
                                        ),
                                    Font =
                                        Enum.Font.GothamMedium,
                                    Text =
                                        tostring(
                                            marker.Text
                                        ),
                                    TextSize = 7,
                                    TextColor3 =
                                        theme.Text,
                                    TextTruncate =
                                        Enum.TextTruncate.AtEnd,
                                    ZIndex = 21,
                                },
                                dot
                            )

                            corner(tag, 5)
                        end
                    end
                end

                local function updateGeometry()
                    local size =
                        holder.AbsoluteSize

                    if size.X <= 1
                        or size.Y <= 1 then

                        return
                    end

                    local availableWidth =
                        math.max(
                            20,
                            size.X - 4
                        )
                    local availableHeight =
                        math.max(
                            20,
                            size.Y - 4
                        )
                    local width
                    local plotHeight

                    if availableWidth
                        / availableHeight
                        > aspect then

                        plotHeight =
                            availableHeight
                        width =
                            plotHeight
                            * aspect
                    else
                        width =
                            availableWidth
                        plotHeight =
                            width / aspect
                    end

                    plot.Size =
                        UDim2.fromOffset(
                            math.floor(width),
                            math.floor(
                                plotHeight
                            )
                        )

                    plot.Position =
                        UDim2.fromOffset(
                            math.floor(
                                (
                                    size.X
                                    - width
                                ) / 2
                            ),
                            math.floor(
                                (
                                    size.Y
                                    - plotHeight
                                ) / 2
                            )
                        )

                    renderPoint()
                    renderMarkers()
                end

                local function setFromScreen(
                    screenPosition
                )
                    if not available then
                        return
                    end

                    local absolute =
                        plot.AbsolutePosition
                    local size =
                        plot.AbsoluteSize

                    if size.X <= 0
                        or size.Y <= 0 then

                        return
                    end

                    object:SetValue({
                        X =
                            (
                                screenPosition.X
                                - absolute.X
                            ) / size.X,
                        Y =
                            1
                            - (
                                (
                                    screenPosition.Y
                                    - absolute.Y
                                ) / size.Y
                            ),
                    })
                end

                function object:SetValue(
                    value,
                    silent
                )
                    local nextValue =
                        normalizePoint(value)
                    local current =
                        self.Value

                    if current
                        and math.abs(
                            current.X
                            - nextValue.X
                        ) < 0.000001
                        and math.abs(
                            current.Y
                            - nextValue.Y
                        ) < 0.000001 then

                        renderPoint()
                        return self
                    end

                    self.Value =
                        nextValue
                    renderPoint()

                    if not silent then
                        self:_emit({
                            X =
                                nextValue.X,
                            Y =
                                nextValue.Y,
                        })
                    end

                    return self
                end

                function object:GetValue()
                    return {
                        X =
                            self.Value.X,
                        Y =
                            self.Value.Y,
                    }
                end

                function object:SetAspectRatio(
                    value
                )
                    aspect =
                        math.max(
                            0.1,
                            tonumber(value)
                            or 1
                        )

                    updateGeometry()
                    return self
                end

                function object:SetMarkers(
                    value
                )
                    markers =
                        type(value)
                        == "table"
                        and value
                        or {}

                    renderMarkers()
                    return self
                end

                function object:SetCornerText(
                    bottomLeft,
                    topRight
                )
                    bottomLeftLabel.Text =
                        tostring(
                            bottomLeft
                            or "BOTTOM LEFT"
                        )
                    topRightLabel.Text =
                        tostring(
                            topRight
                            or "TOP RIGHT"
                        )

                    return self
                end

                function object:SetCornerLabelsVisible(
                    value
                )
                    cornerLabelsVisible =
                        value == true

                    bottomLeftLabel.Visible =
                        cornerLabelsVisible
                    topRightLabel.Visible =
                        cornerLabelsVisible

                    return self
                end

                function object:SetAvailable(
                    value,
                    message
                )
                    available =
                        value == true

                    if message ~= nil then
                        unavailableText =
                            tostring(message)
                    end

                    unavailable.Text =
                        unavailableText
                    unavailable.Visible =
                        not available
                    point.Visible =
                        available

                    return self
                end

                window:_connect(
                    plot.InputBegan,
                    function(input)
                        if input.UserInputType
                                == Enum.UserInputType.MouseButton1
                            or input.UserInputType
                                == Enum.UserInputType.Touch then

                            dragging = true
                            setFromScreen(
                                input.Position
                            )
                        end
                    end
                )

                window:_connect(
                    UserInputService.InputChanged,
                    function(input)
                        if not dragging then
                            return
                        end

                        if input.UserInputType
                                == Enum.UserInputType.MouseMovement
                            or input.UserInputType
                                == Enum.UserInputType.Touch then

                            setFromScreen(
                                input.Position
                            )
                        end
                    end
                )

                window:_connect(
                    UserInputService.InputEnded,
                    function(input)
                        if input.UserInputType
                                == Enum.UserInputType.MouseButton1
                            or input.UserInputType
                                == Enum.UserInputType.Touch then

                            dragging = false
                        end
                    end
                )

                window:_connect(
                    holder:GetPropertyChangedSignal(
                        "AbsoluteSize"
                    ),
                    updateGeometry
                )

                renderPoint()
                renderMarkers()
                task.defer(
                    updateGeometry
                )

                object.Instance = row
                object.Label = label
                object.Plot = plot
                object.Point = point
                object.CoordinateLabel =
                    coordinateLabel

                attachVisibility(
                    object,
                    row,
                    height
                )

                return window
                    :_maybeRegisterConfig(
                        object,
                        options
                    )
            end


            function section:AddActionList(options)
                options = options or {}

                local height =
                    math.max(
                        120,
                        tonumber(options.Height)
                        or 320
                    )
                local rowHeight =
                    math.max(
                        48,
                        tonumber(
                            options.RowHeight
                        )
                        or 60
                    )
                local gap = 6
                local inset = 6
                local row =
                    controlFrame(height)
                local title =
                    new(
                        "TextLabel",
                        {
                            BackgroundTransparency = 1,
                            Size =
                                UDim2.new(
                                    1,
                                    0,
                                    0,
                                    20
                                ),
                            Font =
                                Enum.Font.GothamMedium,
                            Text =
                                tostring(
                                    options.Text
                                    or options.Name
                                    or "Items"
                                ),
                            TextSize = 11,
                            TextColor3 =
                                theme.Text,
                            TextXAlignment =
                                Enum.TextXAlignment.Left,
                            ZIndex = 17,
                        },
                        row
                    )
                local holder =
                    new(
                        "ScrollingFrame",
                        {
                            Name = "ActionListHolder",
                            BackgroundColor3 =
                                theme.Surface,
                            BorderSizePixel = 0,
                            Position =
                                UDim2.fromOffset(
                                    0,
                                    26
                                ),
                            Size =
                                UDim2.new(
                                    1,
                                    0,
                                    1,
                                    -26
                                ),
                            CanvasSize =
                                UDim2.fromOffset(
                                    0,
                                    0
                                ),
                            AutomaticCanvasSize =
                                Enum.AutomaticSize.None,
                            ScrollBarThickness = 4,
                            ScrollingDirection =
                                Enum.ScrollingDirection.Y,
                            VerticalScrollBarInset =
                                Enum.ScrollBarInset.ScrollBar,
                            ClipsDescendants = true,
                            ZIndex = 17,
                        },
                        row
                    )

                corner(holder, 9)
                stroke(
                    holder,
                    theme.Border,
                    0.55,
                    1
                )

                local emptyLabel =
                    new(
                        "TextLabel",
                        {
                            Name = "ActionListEmpty",
                            BackgroundTransparency = 1,
                            Position =
                                UDim2.fromOffset(
                                    12,
                                    12
                                ),
                            Size =
                                UDim2.new(
                                    1,
                                    -24,
                                    0,
                                    58
                                ),
                            Font =
                                Enum.Font.Gotham,
                            Text =
                                tostring(
                                    options.EmptyText
                                    or "No items."
                                ),
                            TextSize = 10,
                            TextColor3 =
                                theme.MutedText,
                            TextWrapped = true,
                            TextXAlignment =
                                Enum.TextXAlignment.Left,
                            TextYAlignment =
                                Enum.TextYAlignment.Top,
                            Visible = true,
                            ZIndex = 19,
                        },
                        holder
                    )

                local object = {
                    Instance = row,
                    Holder = holder,
                    Title = title,
                    EmptyLabel = emptyLabel,
                    Items = {},
                    Value = {},
                    Visible = true,
                    _signature = nil,
                    _rowConnections = {},
                }

                local function disconnectRows()
                    for _, connection in ipairs(
                        object._rowConnections
                    ) do
                        pcall(function()
                            connection:Disconnect()
                        end)
                    end

                    object._rowConnections = {}
                end

                local function clearRows()
                    disconnectRows()

                    for _, child in ipairs(
                        holder:GetChildren()
                    ) do
                        if child.Name
                            == "ActionListRow" then

                            child:Destroy()
                        end
                    end
                end

                local function toneColor(tone)
                    tone =
                        string.lower(
                            tostring(
                                tone or ""
                            )
                        )

                    if tone == "danger"
                        or tone == "dead" then

                        return theme.Danger
                    elseif tone == "warning" then
                        return theme.Warning
                    elseif tone == "success"
                        or tone == "alive" then

                        return theme.Success
                    end

                    return theme.Accent
                end

                local function itemSignature(items)
                    local parts = {}

                    for index, item in ipairs(
                        items
                    ) do
                        parts[#parts + 1] =
                            table.concat({
                                tostring(index),
                                tostring(
                                    item.Key
                                    or item.Id
                                    or ""
                                ),
                                tostring(
                                    item.Text
                                    or item.Name
                                    or ""
                                ),
                                tostring(
                                    item.Subtext
                                    or item.Description
                                    or ""
                                ),
                                tostring(
                                    item.ButtonText
                                    or options.ButtonText
                                    or "Action"
                                ),
                                tostring(
                                    item.Disabled
                                    == true
                                ),
                                tostring(
                                    item.Tone
                                    or ""
                                ),
                            }, "|")
                    end

                    return table.concat(
                        parts,
                        "\n"
                    )
                end

                local function renderedRowCount()
                    local count = 0

                    for _, child in ipairs(
                        holder:GetChildren()
                    ) do
                        if child.Name
                            == "ActionListRow" then

                            count += 1
                        end
                    end

                    return count
                end

                local function render()
                    local items =
                        object.Items
                    local signature =
                        itemSignature(
                            items
                        )
                    local currentRows =
                        renderedRowCount()

                    -- Signature caching is valid ONLY when the UI rows actually
                    -- exist. An earlier failed render must never poison future
                    -- retries with the same data signature.
                    if object._signature
                        == signature then

                        if #items == 0
                            and currentRows == 0 then

                            emptyLabel.Visible =
                                true
                            holder.CanvasSize =
                                UDim2.fromOffset(
                                    0,
                                    82
                                )

                            return true
                        elseif #items > 0
                            and currentRows
                                == #items then

                            emptyLabel.Visible =
                                false

                            return true
                        end
                    end

                    -- Do not commit the signature until every row succeeds.
                    object._signature =
                        nil

                    clearRows()
                    emptyLabel.Visible =
                        #items == 0

                    if #items == 0 then
                        holder.CanvasSize =
                            UDim2.fromOffset(
                                0,
                                82
                            )
                        object._signature =
                            signature

                        return true
                    end

                    local built = 0

                    for index, item in ipairs(
                        items
                    ) do
                        local ok,
                            renderError =
                                pcall(function()
                                    local disabled =
                                        item.Disabled
                                        == true
                                    local y =
                                        inset
                                        + (
                                            index - 1
                                        )
                                        * (
                                            rowHeight
                                            + gap
                                        )
                                    local actionWidth =
                                        math.max(
                                            84,
                                            tonumber(
                                                options.ActionWidth
                                            )
                                            or 104
                                        )
                                    local entry =
                                        new(
                                            "Frame",
                                            {
                                                Name =
                                                    "ActionListRow",
                                                BackgroundColor3 =
                                                    theme.Surface2,
                                                BorderSizePixel =
                                                    0,
                                                Position =
                                                    UDim2.fromOffset(
                                                        inset,
                                                        y
                                                    ),
                                                Size =
                                                    UDim2.new(
                                                        1,
                                                        -inset * 2
                                                            - 4,
                                                        0,
                                                        rowHeight
                                                    ),
                                                ZIndex = 18,
                                            },
                                            holder
                                        )

                                    corner(
                                        entry,
                                        8
                                    )
                                    stroke(
                                        entry,
                                        theme.Border,
                                        0.62,
                                        1
                                    )

                                    new(
                                        "TextLabel",
                                        {
                                            BackgroundTransparency =
                                                1,
                                            Position =
                                                UDim2.fromOffset(
                                                    10,
                                                    6
                                                ),
                                            Size =
                                                UDim2.new(
                                                    1,
                                                    -actionWidth
                                                        - 28,
                                                    0,
                                                    18
                                                ),
                                            Font =
                                                Enum.Font.GothamMedium,
                                            Text =
                                                tostring(
                                                    item.Text
                                                    or item.Name
                                                    or (
                                                        "Item "
                                                        .. tostring(
                                                            index
                                                        )
                                                    )
                                                ),
                                            TextSize = 10,
                                            TextColor3 =
                                                theme.Text,
                                            TextXAlignment =
                                                Enum.TextXAlignment.Left,
                                            ZIndex = 19,
                                        },
                                        entry
                                    )

                                    new(
                                        "TextLabel",
                                        {
                                            BackgroundTransparency =
                                                1,
                                            Position =
                                                UDim2.fromOffset(
                                                    10,
                                                    27
                                                ),
                                            Size =
                                                UDim2.new(
                                                    1,
                                                    -actionWidth
                                                        - 28,
                                                    0,
                                                    math.max(
                                                        14,
                                                        rowHeight
                                                        - 33
                                                    )
                                                ),
                                            Font =
                                                Enum.Font.Gotham,
                                            Text =
                                                tostring(
                                                    item.Subtext
                                                    or item.Description
                                                    or ""
                                                ),
                                            TextSize = 9,
                                            TextColor3 =
                                                theme.MutedText,
                                            TextXAlignment =
                                                Enum.TextXAlignment.Left,
                                            TextYAlignment =
                                                Enum.TextYAlignment.Top,
                                            TextWrapped = true,
                                            ZIndex = 19,
                                        },
                                        entry
                                    )

                                    local action =
                                        new(
                                            "TextButton",
                                            {
                                                BackgroundColor3 =
                                                    disabled
                                                    and theme.Surface3
                                                    or toneColor(
                                                        item.Tone
                                                    ),
                                                BorderSizePixel =
                                                    0,
                                                AnchorPoint =
                                                    Vector2.new(
                                                        1,
                                                        0.5
                                                    ),
                                                Position =
                                                    UDim2.new(
                                                        1,
                                                        -8,
                                                        0.5,
                                                        0
                                                    ),
                                                Size =
                                                    UDim2.fromOffset(
                                                        actionWidth,
                                                        32
                                                    ),
                                                Font =
                                                    Enum.Font.GothamMedium,
                                                Text =
                                                    tostring(
                                                        item.ButtonText
                                                        or options.ButtonText
                                                        or "Action"
                                                    ),
                                                TextSize = 9,
                                                TextColor3 =
                                                    disabled
                                                    and theme.MutedText
                                                    or theme.Text,
                                                AutoButtonColor =
                                                    not disabled,
                                                ZIndex = 20,
                                            },
                                            entry
                                        )

                                    corner(
                                        action,
                                        7
                                    )

                                    if not disabled then
                                        local connection =
                                            action
                                                .MouseButton1Click
                                                :Connect(function()
                                                    safeCall(
                                                        options.OnAction
                                                        or options.Callback,
                                                        item,
                                                        index,
                                                        object
                                                    )
                                                end)

                                        table.insert(
                                            object._rowConnections,
                                            connection
                                        )
                                    end

                                    built += 1
                                end)

                        if not ok then
                            -- IMPORTANT: signature remains nil, so the next
                            -- refresh retries instead of being cached forever.
                            object._signature =
                                nil

                            warn(
                                "[Kira UI ActionList row]",
                                renderError
                            )

                            clearRows()
                            emptyLabel.Visible =
                                true
                            emptyLabel.Text =
                                "Action list row render failed: "
                                .. tostring(
                                    renderError
                                )
                            holder.CanvasSize =
                                UDim2.fromOffset(
                                    0,
                                    110
                                )

                            return false,
                                renderError
                        end
                    end

                    emptyLabel.Visible =
                        built == 0

                    holder.CanvasSize =
                        UDim2.fromOffset(
                            0,
                            inset * 2
                            + built
                                * rowHeight
                            + math.max(
                                0,
                                built - 1
                            ) * gap
                        )

                    if built ~= #items then
                        object._signature =
                            nil

                        return false,
                            "Rendered "
                            .. tostring(
                                built
                            )
                            .. "/"
                            .. tostring(
                                #items
                            )
                            .. " rows"
                    end

                    -- Commit cache only after successful complete render.
                    object._signature =
                        signature

                    return true
                end

                function object:SetItems(items)
                    local nextItems = {}

                    if type(items)
                        == "table" then

                        for _, item in ipairs(
                            items
                        ) do
                            if type(item)
                                == "table" then

                                nextItems[
                                    #nextItems + 1
                                ] = item
                            else
                                nextItems[
                                    #nextItems + 1
                                ] = {
                                    Text =
                                        tostring(
                                            item
                                        ),
                                }
                            end
                        end
                    end

                    self.Items =
                        nextItems
                    self.Value =
                        nextItems

                    return render()
                end

                function object:GetRenderedRowCount()
                    local count = 0

                    for _, child in ipairs(
                        holder:GetChildren()
                    ) do
                        if child.Name
                            == "ActionListRow" then

                            count += 1
                        end
                    end

                    return count
                end

                function object:Invalidate()
                    self._signature =
                        nil

                    return self
                end

                function object:Retry()
                    self._signature =
                        nil

                    return render()
                end

                function object:GetItems()
                    return self.Items
                end

                function object:SetEmptyText(value)
                    emptyLabel.Text =
                        tostring(
                            value
                            or "No items."
                        )
                    return self
                end

                function object:Clear()
                    self.Items = {}
                    self.Value = {}
                    self._signature = nil
                    clearRows()
                    emptyLabel.Visible = true
                    holder.CanvasSize =
                        UDim2.fromOffset(
                            0,
                            82
                        )
                    return self
                end

                function object:SetText(value)
                    title.Text =
                        tostring(
                            value or ""
                        )
                    return self
                end

                attachVisibility(
                    object,
                    row,
                    height
                )

                object:SetItems(
                    options.Items
                    or {}
                )

                return object
            end

            function section:AddMaterialStrip(options)
                options = options or {}

                local function readItems()
                    if type(options.Items) == "function" then
                        local ok, result =
                            pcall(options.Items)

                        return ok
                            and type(result) == "table"
                            and result
                            or {}
                    end

                    return type(options.Items) == "table"
                        and options.Items
                        or {}
                end

                local hideLabel =
                    options.HideLabel == true

                local row =
                    controlFrame(
                        hideLabel
                            and 62
                            or 84
                    )

                if not hideLabel then
                    new("TextLabel", {
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(0, 0),
                        Size = UDim2.new(1, 0, 0, 18),
                        Font = Enum.Font.Gotham,
                        Text =
                            string.upper(
                                tostring(
                                    options.Text
                                    or "Materials"
                                )
                            ),
                        TextSize = 10,
                        TextColor3 = theme.MutedText,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = 17,
                    }, row)
                end

                local holder = new("Frame", {
                    BackgroundColor3 = theme.Surface3,
                    BorderSizePixel = 0,
                    Position =
                        hideLabel
                        and UDim2.fromOffset(0, 0)
                        or UDim2.fromOffset(0, 22),
                    Size = UDim2.new(1, 0, 0, 58),
                    ZIndex = 17,
                }, row)

                corner(holder, 10)
                stroke(holder, theme.Border, 0.4, 1)
                padding(holder, 6, 6, 6, 6)

                new("UIGridLayout", {
                    CellPadding = UDim2.fromOffset(6, 0),
                    CellSize = UDim2.new(0.25, -5, 1, 0),
                    FillDirectionMaxCells = 4,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }, holder)

                local object = {
                    Instance = row,
                    Holder = holder,
                }

                local function clear()
                    for _, child in ipairs(
                        holder:GetChildren()
                    ) do
                        if child:IsA("GuiObject") then
                            child:Destroy()
                        end
                    end
                end

                local function cloneImage(source, parent)
                    -- Some materials use ImageLabel, but ScrapImage in this
                    -- game can be a TextLabel. Clone the native GuiObject
                    -- regardless of concrete GUI class so its exact icon/text
                    -- styling is preserved.
                    if not source
                        or not source:IsA("GuiObject")
                    then
                        return nil
                    end

                    local ok, clone =
                        pcall(function()
                            return source:Clone()
                        end)

                    if not ok or not clone then
                        return nil
                    end

                    clone.Name = "GameMaterialVisual"
                    clone.AnchorPoint = Vector2.zero
                    clone.Position = UDim2.fromOffset(7, 8)
                    clone.Size = UDim2.fromOffset(26, 26)
                    clone.BackgroundTransparency = 1
                    clone.Visible = true
                    clone.ZIndex = 19
                    clone.Parent = parent

                    -- A cloned button should be visual-only inside KiraUI.
                    if clone:IsA("GuiButton") then
                        clone.Active = false
                        clone.Selectable = false
                        clone.AutoButtonColor = false
                    end

                    for _, child in ipairs(
                        clone:GetDescendants()
                    ) do
                        if child:IsA("LocalScript")
                            or child:IsA("Script")
                            or child:IsA("ModuleScript")
                        then
                            child:Destroy()
                        elseif child:IsA("GuiButton") then
                            child.Active = false
                            child.Selectable = false
                            child.AutoButtonColor = false
                        end
                    end

                    return clone
                end

                function object:Refresh()
                    clear()

                    for index, item in ipairs(
                        readItems()
                    ) do
                        local card = new("Frame", {
                            BackgroundColor3 = theme.Surface2,
                            BorderSizePixel = 0,
                            LayoutOrder = index,
                            ZIndex = 18,
                        }, holder)

                        corner(card, 8)

                        cloneImage(
                            item.ImageSource,
                            card
                        )

                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Position = UDim2.fromOffset(39, 5),
                            Size = UDim2.new(1, -43, 0, 16),
                            Font = Enum.Font.Gotham,
                            Text = tostring(item.Name or "?"),
                            TextSize = 9,
                            TextColor3 = theme.MutedText,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            ZIndex = 19,
                        }, card)

                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Position = UDim2.fromOffset(39, 20),
                            Size = UDim2.new(1, -43, 0, 25),
                            Font = Enum.Font.GothamBold,
                            Text = tostring(item.Amount or "?"),
                            TextSize = 13,
                            TextColor3 = theme.Text,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            ZIndex = 19,
                        }, card)
                    end

                    return self
                end

                object:Refresh()
                return object
            end

            function section:AddCraftCatalog(options)
                options = options or {}

                local height =
                    math.max(
                        220,
                        tonumber(options.Height)
                            or 430
                    )

                local minCellWidth =
                    math.max(
                        92,
                        tonumber(options.MinCellWidth)
                            or 122
                    )

                local maxColumns =
                    math.max(
                        2,
                        math.floor(
                            tonumber(options.MaxColumns)
                                or 5
                        )
                    )

                local gap =
                    math.max(
                        4,
                        tonumber(options.Gap)
                            or 8
                    )

                local function copyArray(values)
                    local out = {}

                    for _, value in ipairs(
                        values or {}
                    ) do
                        out[#out + 1] =
                            tostring(value)
                    end

                    return out
                end

                local function readItems()
                    if type(options.Items) == "function" then
                        local ok, result =
                            pcall(options.Items)

                        return ok
                            and type(result) == "table"
                            and result
                            or {}
                    end

                    return type(options.Items) == "table"
                        and options.Items
                        or {}
                end

                local object =
                    makeValueObject(
                        normalizeSelectedValues(
                            options.Default
                                or options.Value
                                or {}
                        ),
                        options.Callback
                    )

                local hideLabel =
                    options.HideLabel == true

                local row =
                    controlFrame(height)

                if not hideLabel then
                    new("TextLabel", {
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(0, 0),
                        Size = UDim2.new(1, 0, 0, 18),
                        Font = Enum.Font.Gotham,
                        Text =
                            string.upper(
                                tostring(
                                    options.Text
                                    or "Craft Items"
                                )
                            ),
                        TextSize = 10,
                        TextColor3 = theme.MutedText,
                        TextXAlignment =
                            Enum.TextXAlignment.Left,
                        TextTruncate =
                            Enum.TextTruncate.AtEnd,
                        ZIndex = 17,
                    }, row)
                end

                local list =
                    new("ScrollingFrame", {
                        Name = "CraftCatalog",
                        BackgroundColor3 =
                            theme.Surface3,
                        BorderSizePixel = 0,
                        Position =
                            hideLabel
                            and UDim2.fromOffset(
                                0,
                                0
                            )
                            or UDim2.fromOffset(
                                0,
                                22
                            ),
                        Size =
                            hideLabel
                            and UDim2.new(
                                1,
                                0,
                                1,
                                0
                            )
                            or UDim2.new(
                                1,
                                0,
                                1,
                                -22
                            ),
                        CanvasSize =
                            UDim2.fromOffset(
                                0,
                                0
                            ),
                        ScrollBarThickness = 3,
                        ScrollBarImageColor3 =
                            theme.Border,
                        ScrollBarImageTransparency =
                            0.12,
                        ScrollingDirection =
                            Enum.ScrollingDirection.Y,
                        ElasticBehavior =
                            Enum.ElasticBehavior.WhenScrollable,
                        ClipsDescendants = true,
                        ZIndex = 17,
                    }, row)

                corner(list, 10)
                stroke(
                    list,
                    theme.Border,
                    0.35,
                    1
                )
                padding(
                    list,
                    8,
                    8,
                    8,
                    8
                )

                local listLayout =
                    new("UIListLayout", {
                        Padding =
                            UDim.new(
                                0,
                                10
                            ),
                        SortOrder =
                            Enum.SortOrder.LayoutOrder,
                    }, list)

                local tierBlocks = {}

                local chosenLookup = selectedLookup(object.Value)

                local function clear()
                    tierBlocks = {}

                    for _, child in ipairs(
                        list:GetChildren()
                    ) do
                        if child:IsA("GuiObject") then
                            child:Destroy()
                        end
                    end
                end

                local function makeNativePassive(root)
                    if not root then
                        return
                    end

                    for _, obj in ipairs(
                        root:GetDescendants()
                    ) do
                        if obj:IsA("LocalScript")
                            or obj:IsA("Script")
                            or obj:IsA("ModuleScript")
                        then
                            obj:Destroy()
                        elseif obj:IsA("GuiButton") then
                            obj.Active = false
                            obj.Selectable = false
                            obj.AutoButtonColor = false
                        end
                    end

                    if root:IsA("GuiButton") then
                        root.Active = false
                        root.Selectable = false
                        root.AutoButtonColor = false
                    end
                end

                local function dimSoldOutNative(
                    root,
                    soldOutNode
                )
                    if not root then
                        return
                    end

                    local function belongsToSoldOut(obj)
                        return soldOutNode
                            and (
                                obj == soldOutNode
                                or obj:IsDescendantOf(
                                    soldOutNode
                                )
                            )
                    end

                    local all = {root}

                    for _, obj in ipairs(
                        root:GetDescendants()
                    ) do
                        all[#all + 1] = obj
                    end

                    for _, obj in ipairs(all) do
                        if obj:IsA("GuiObject")
                            and not belongsToSoldOut(
                                obj
                            )
                        then
                            if obj:IsA("ImageLabel")
                                or obj:IsA("ImageButton")
                            then
                                obj.ImageTransparency =
                                    math.clamp(
                                        obj.ImageTransparency
                                            + 0.72,
                                        0,
                                        1
                                    )
                            elseif obj:IsA("TextLabel")
                                or obj:IsA("TextButton")
                                or obj:IsA("TextBox")
                            then
                                obj.TextTransparency =
                                    math.clamp(
                                        obj.TextTransparency
                                            + 0.66,
                                        0,
                                        1
                                    )
                            end

                            if obj.BackgroundTransparency
                                < 1
                            then
                                obj.BackgroundTransparency =
                                    math.clamp(
                                        obj.BackgroundTransparency
                                            + 0.50,
                                        0,
                                        1
                                    )
                            end
                        end
                    end
                end

                local function cloneNativeRecipe(
                    source,
                    holder,
                    soldOut
                )
                    if not source
                        or not source:IsA("GuiObject")
                    then
                        return nil
                    end

                    -- IMPORTANT:
                    -- Do NOT clone the recipe root itself.
                    --
                    -- Example game hierarchy:
                    -- Tier1["Crafting Bench 2"]
                    -- ├─ UICorner
                    -- ├─ UIStroke
                    -- ├─ ImageLabel
                    -- ├─ Price
                    -- └─ SoldOut
                    --
                    -- We create our own transparent Kira container and clone
                    -- ONLY the useful CONTENT children. Therefore the item's
                    -- own UICorner/UIStroke can never enter KiraUI at all.
                    local cloneRoot =
                        new("Frame", {
                            Name =
                                "NativeCraftContent_"
                                .. tostring(
                                    source.Name
                                ),
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            Position =
                                UDim2.fromOffset(
                                    0,
                                    0
                                ),
                            Size =
                                UDim2.fromScale(
                                    1,
                                    1
                                ),
                            ClipsDescendants = false,
                            ZIndex = 20,
                        }, holder)

                    local soldOutClone =
                        nil

                    for _, child in ipairs(
                        source:GetChildren()
                    ) do
                        -- Explicitly reject root-decoration objects.
                        -- This is stronger than cloning the root and deleting
                        -- afterward: these instances are never cloned at all.
                        if not child:IsA("UICorner")
                            and not child:IsA("UIStroke")
                            and not child:IsA("UIAspectRatioConstraint")
                            and not child:IsA("UIGridLayout")
                            and not child:IsA("UIListLayout")
                            and not child:IsA("UIPadding")
                        then
                            local ok, childClone =
                                pcall(function()
                                    return child:Clone()
                                end)

                            if ok
                                and childClone
                            then
                                childClone.Parent =
                                    cloneRoot

                                if childClone.Name
                                    == "SoldOut"
                                    and childClone:IsA(
                                        "GuiObject"
                                    )
                                then
                                    soldOutClone =
                                        childClone
                                end
                            end
                        end
                    end

                    makeNativePassive(
                        cloneRoot
                    )

                    -- Keep the game's own SoldOut subtree readable, but dim
                    -- the rest of the copied native content more strongly.
                    if soldOut then
                        dimSoldOutNative(
                            cloneRoot,
                            soldOutClone
                        )
                    end

                    return cloneRoot
                end

                local function updateCanvas()
                    list.CanvasSize =
                        UDim2.fromOffset(
                            0,
                            math.max(
                                0,
                                listLayout.AbsoluteContentSize.Y
                                    + 16
                            )
                        )
                end

                local function updateTierSizes()
                    local available =
                        math.max(
                            180,
                            list.AbsoluteSize.X
                                - 20
                        )

                    local columns =
                        math.clamp(
                            math.floor(
                                (
                                    available
                                    + gap
                                )
                                / (
                                    minCellWidth
                                    + gap
                                )
                            ),
                            2,
                            maxColumns
                        )

                    local cellWidth =
                        math.floor(
                            (
                                available
                                - gap
                                    * (
                                        columns
                                        - 1
                                    )
                            )
                            / columns
                        )

                    -- Keep the cards square like the native CraftingTable.
                    local cellHeight =
                        cellWidth

                    for _, block in ipairs(
                        tierBlocks
                    ) do
                        local count =
                            block.Count

                        local rows =
                            math.max(
                                1,
                                math.ceil(
                                    count
                                    / columns
                                )
                            )

                        block.Grid.CellPadding =
                            UDim2.fromOffset(
                                gap,
                                gap
                            )

                        block.Grid.CellSize =
                            UDim2.fromOffset(
                                cellWidth,
                                cellHeight
                            )

                        block.Grid.FillDirectionMaxCells =
                            columns

                        block.Holder.Size =
                            UDim2.new(
                                1,
                                0,
                                0,
                                rows
                                    * cellHeight
                                    + math.max(
                                        0,
                                        rows - 1
                                    )
                                        * gap
                            )

                        block.Frame.Size =
                            UDim2.new(
                                1,
                                0,
                                0,
                                block.Holder.Size.Y.Offset
                            )
                    end

                    task.defer(
                        updateCanvas
                    )
                end

                local function render()
                    clear()

                    local items =
                        readItems()

                    if #items == 0 then
                        new("TextLabel", {
                            BackgroundTransparency = 1,
                            Size =
                                UDim2.new(
                                    1,
                                    0,
                                    0,
                                    56
                                ),
                            Font = Enum.Font.Gotham,
                            Text =
                                tostring(
                                    options.EmptyText
                                    or "No craft items"
                                ),
                            TextSize = 10,
                            TextColor3 =
                                theme.MutedText,
                            TextWrapped = true,
                            ZIndex = 19,
                        }, list)

                        task.defer(
                            updateCanvas
                        )

                        return
                    end

                    local chosen = chosenLookup

                    local grouped = {}

                    for _, item in ipairs(items) do
                        local tier =
                            math.clamp(
                                math.floor(
                                    tonumber(
                                        item.Tier
                                    ) or 1
                                ),
                                1,
                                99
                            )

                        grouped[tier] =
                            grouped[tier]
                            or {}

                        table.insert(
                            grouped[tier],
                            item
                        )
                    end

                    local tiers = {}

                    for tier in pairs(grouped) do
                        tiers[#tiers + 1] =
                            tier
                    end

                    table.sort(tiers)

                    for tierOrder, tier in ipairs(
                        tiers
                    ) do
                        local tierItems =
                            grouped[tier]

                        -- One independent grid block per Tier.
                        -- There is intentionally NO "TIER N" / "NEEDS
                        -- CRAFTING BENCH N" separator. The new block itself
                        -- forces the next Tier onto a fresh row, matching the
                        -- game's visual flow without extra break text.
                        local tierFrame =
                            new("Frame", {
                                Name =
                                    "CraftTier_"
                                    .. tostring(
                                        tier
                                    ),
                                BackgroundTransparency = 1,
                                Size =
                                    UDim2.new(
                                        1,
                                        0,
                                        0,
                                        132
                                    ),
                                LayoutOrder =
                                    tierOrder,
                                ZIndex = 18,
                            }, list)

                        local holder =
                            new("Frame", {
                                Name = "Grid",
                                BackgroundTransparency = 1,
                                Position =
                                    UDim2.fromOffset(
                                        0,
                                        0
                                    ),
                                Size =
                                    UDim2.new(
                                        1,
                                        0,
                                        0,
                                        128
                                    ),
                                ZIndex = 18,
                            }, tierFrame)

                        local grid =
                            new("UIGridLayout", {
                                CellPadding =
                                    UDim2.fromOffset(
                                        gap,
                                        gap
                                    ),
                                CellSize =
                                    UDim2.fromOffset(
                                        minCellWidth,
                                        minCellWidth
                                    ),
                                FillDirection =
                                    Enum.FillDirection.Horizontal,
                                FillDirectionMaxCells =
                                    maxColumns,
                                HorizontalAlignment =
                                    Enum.HorizontalAlignment.Center,
                                SortOrder =
                                    Enum.SortOrder.LayoutOrder,
                            }, holder)

                        tierBlocks[
                            #tierBlocks + 1
                        ] = {
                            Frame = tierFrame,
                            Holder = holder,
                            Grid = grid,
                            Count = #tierItems,
                        }

                        for index, item in ipairs(
                            tierItems
                        ) do
                            local key =
                                tostring(
                                    item.Key
                                    or item.Name
                                    or index
                                )

                            local soldOut =
                                item.SoldOut == true

                            local selectable =
                                item.Selectable
                                    ~= false
                                and not soldOut

                            local isSelected =
                                chosen[key] == true
                                and not soldOut

                            local tile =
                                new("Frame", {
                                    Name =
                                        "CraftTile_"
                                        .. key,
                                    BackgroundColor3 =
                                        theme.Surface2,
                                    BackgroundTransparency =
                                        soldOut
                                        and 0.42
                                        or 0,
                                    BorderSizePixel = 0,
                                    LayoutOrder = index,
                                    ClipsDescendants = true,
                                    ZIndex = 19,
                                }, holder)

                            new("UICorner", {
                                CornerRadius =
                                    UDim.new(
                                        0.15,
                                        0
                                    ),
                            }, tile)

                            local tileStroke =
                                stroke(
                                    tile,
                                    isSelected
                                        and theme.Accent
                                        or theme.Border,
                                    soldOut
                                        and 0.68
                                        or 0.30,
                                    isSelected
                                        and 2
                                        or 1
                                )

                            cloneNativeRecipe(
                                item.NativeSource,
                                tile,
                                soldOut
                            )

                            -- Fallback only if the native recipe was unavailable.
                            if not item.NativeSource
                                or not item.NativeSource:IsA(
                                    "GuiObject"
                                )
                            then
                                new("TextLabel", {
                                    BackgroundTransparency = 1,
                                    Position =
                                        UDim2.fromOffset(
                                            8,
                                            8
                                        ),
                                    Size =
                                        UDim2.new(
                                            1,
                                            -16,
                                            1,
                                            -16
                                        ),
                                    Font =
                                        Enum.Font.GothamBold,
                                    Text =
                                        tostring(
                                            item.Name
                                            or key
                                        ),
                                    TextSize = 10,
                                    TextColor3 =
                                        soldOut
                                        and theme.MutedText
                                        or theme.Text,
                                    TextWrapped = true,
                                    ZIndex = 40,
                                }, tile)
                            end

                            -- Transparent interaction layer above the cloned
                            -- native UI. This lets the Kira grid be selectable
                            -- without modifying the game's real CraftingTable.
                            local click =
                                new("TextButton", {
                                    Name =
                                        "Select_"
                                        .. key,
                                    BackgroundTransparency = 1,
                                    BorderSizePixel = 0,
                                    Size =
                                        UDim2.fromScale(
                                            1,
                                            1
                                        ),
                                    Text = "",
                                    AutoButtonColor = false,
                                    Active = selectable,
                                    Selectable = false,
                                    ZIndex = 100,
                                }, tile)

                            if selectable then
                                window:_connect(
                                    click.MouseButton1Click,
                                    function()
                                        object:Select(
                                            key,
                                            not object:IsSelected(
                                                key
                                            ),
                                            false
                                        )
                                    end
                                )
                            end
                        end
                    end

                    updateTierSizes()
                    task.defer(
                        updateTierSizes
                    )
                end

                function object:IsSelected(value)
                    value =
                        tostring(
                            value or ""
                        )
                    return chosenLookup[value] == true
                end

                function object:GetSelectedSet()
                    return copySelectedLookup(chosenLookup)
                end

                function object:SetValue(values, silent)
                    local nextValues =
                        normalizeSelectedValues(
                            values
                        )

                    local changed =
                        #nextValues
                        ~= #(
                            self.Value
                            or {}
                        )

                    if not changed then
                        for index, value in ipairs(
                            nextValues
                        ) do
                            if self.Value[index]
                                ~= value
                            then
                                changed = true
                                break
                            end
                        end
                    end

                    self.Value =
                        nextValues
                    chosenLookup = selectedLookup(nextValues)

                    render()

                    if not silent
                        and changed
                    then
                        self:_emit(
                            copyArray(
                                self.Value
                            )
                        )
                    end

                    return self
                end

                function object:GetValues()
                    return copyArray(
                        self.Value
                    )
                end

                function object:Select(
                    value,
                    enabled,
                    silent
                )
                    value =
                        tostring(
                            value or ""
                        )

                    if value == "" then
                        return self
                    end

                    local currently =
                        self:IsSelected(
                            value
                        )

                    local wantsEnabled =
                        enabled ~= false

                    if currently
                        == wantsEnabled
                    then
                        return self
                    end

                    local nextValues = {}

                    for _, current in ipairs(
                        self.Value or {}
                    ) do
                        if current ~= value then
                            nextValues[
                                #nextValues + 1
                            ] = current
                        end
                    end

                    if wantsEnabled then
                        nextValues[
                            #nextValues + 1
                        ] = value
                    end

                    return self:SetValue(
                        nextValues,
                        silent
                    )
                end

                function object:Clear(silent)
                    return self:SetValue(
                        {},
                        silent
                    )
                end

                function object:Refresh()
                    render()
                    return self
                end

                window:_connect(
                    listLayout:GetPropertyChangedSignal(
                        "AbsoluteContentSize"
                    ),
                    updateCanvas
                )

                window:_connect(
                    list:GetPropertyChangedSignal(
                        "AbsoluteSize"
                    ),
                    updateTierSizes
                )

                render()

                object.Instance = row
                object.List = list

                return window:_maybeRegisterConfig(
                    object,
                    options
                )
            end

            function section:AddButton(options)
                if type(options) == "string" then
                    options = { Text = options }
                else
                    options = options or {}
                end

                local row = controlFrame(options.Height or 38)
                local hasIcon =
                    KiraUI.ResolveIcon(options.Icon) ~= nil
                local buttonText =
                    tostring(options.Text or "Button")

                local baseColor =
                    typeof(options.BackgroundColor) == "Color3"
                    and options.BackgroundColor
                    or (
                        options.Danger
                        and theme.Danger
                        or theme.Surface3
                    )

                local hoverColor =
                    typeof(options.HoverColor) == "Color3"
                    and options.HoverColor
                    or (
                        options.Danger
                        and baseColor
                        or theme.AccentSoft
                    )

                local hoverTween = nil
                local hovering = false

                local button = new("TextButton", {
                    BackgroundColor3 = baseColor,
                    BorderSizePixel = 0,
                    Size = UDim2.fromScale(1, 1),
                    Font = Enum.Font.GothamMedium,
                    Text = hasIcon and "" or buttonText,
                    TextSize = tonumber(options.TextSize) or 13,
                    TextColor3 = theme.Text,
                    TextXAlignment =
                        Enum.TextXAlignment.Center,
                    AutoButtonColor = false,
                    ZIndex = 17,
                }, row)
                corner(button, 8)
                outline(button, theme.Border, 0.55)

                local buttonIcon = createImageIcon(
                    button,
                    options.Icon,
                    {
                        AnchorPoint =
                            Vector2.new(0, 0.5),
                        Position =
                            UDim2.new(0, 12, 0.5, 0),
                        Size = UDim2.fromOffset(
                            tonumber(options.IconSize) or 16,
                            tonumber(options.IconSize) or 16
                        ),
                        ImageColor3 =
                            options.IconColor
                            or theme.Text,
                        ZIndex = 18,
                    }
                )

                -- IMPORTANT:
                -- Do not parent UIPadding to an icon button.
                -- UIPadding also offsets child GuiObjects, which used to push
                -- the ImageLabel into the button text (the overlap bug).
                local buttonTextLabel = nil

                if buttonIcon then
                    buttonTextLabel = new(
                        "TextLabel",
                        {
                            Name = "ButtonText",
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            Position =
                                UDim2.fromOffset(40, 0),
                            Size =
                                UDim2.new(1, -52, 1, 0),
                            Font = Enum.Font.GothamMedium,
                            Text = buttonText,
                            TextSize =
                                tonumber(options.TextSize)
                                or 13,
                            TextColor3 = theme.Text,
                            TextXAlignment =
                                options.TextXAlignment
                                or Enum.TextXAlignment.Left,
                            TextYAlignment =
                                Enum.TextYAlignment.Center,
                            TextTruncate =
                                Enum.TextTruncate.AtEnd,
                            ZIndex = 18,
                        },
                        button
                    )
                end

                local function applyButtonColor(
                    color,
                    animated
                )
                    if hoverTween then
                        pcall(function()
                            hoverTween:Cancel()
                        end)
                        hoverTween = nil
                    end

                    if animated then
                        hoverTween = TweenService:Create(
                            button,
                            TweenInfo.new(0.12),
                            {
                                BackgroundColor3 = color,
                            }
                        )
                        hoverTween:Play()
                    else
                        button.BackgroundColor3 = color
                    end
                end

                window:_connect(
                    button.MouseEnter,
                    function()
                        hovering = true
                        applyButtonColor(
                            hoverColor,
                            true
                        )
                    end
                )

                window:_connect(
                    button.MouseLeave,
                    function()
                        hovering = false
                        applyButtonColor(
                            baseColor,
                            true
                        )
                    end
                )

                window:_connect(
                    button.MouseButton1Click,
                    function()
                        safeCall(options.Callback)
                    end
                )

                local object = {
                    Instance = row,
                    Button = button,
                    Icon = buttonIcon,
                    Label = buttonTextLabel,
                }

                function object:SetText(text)
                    text = tostring(text or "")

                    if self.Label then
                        self.Label.Text = text
                    else
                        button.Text = text
                    end

                    return self
                end

                function object:SetTextSize(size)
                    size = tonumber(size)

                    if not size then
                        return self
                    end

                    if self.Label then
                        self.Label.TextSize = size
                    else
                        button.TextSize = size
                    end

                    return self
                end

                function object:SetIcon(icon)
                    if self.Icon then
                        setImageIcon(self.Icon, icon)
                    end

                    return self
                end

                function object:SetIconRotation(rotation)
                    if self.Icon then
                        self.Icon.Rotation =
                            tonumber(rotation) or 0
                    end

                    return self
                end

                function object:SetBackgroundColor(
                    color,
                    nextHoverColor
                )
                    if typeof(color) == "Color3" then
                        baseColor = color
                    end

                    if typeof(nextHoverColor) == "Color3" then
                        hoverColor = nextHoverColor
                    end

                    -- Any old MouseEnter/MouseLeave tween is cancelled first.
                    -- Otherwise a tween created before the accordion state
                    -- changed can finish later and restore the obsolete color.
                    applyButtonColor(
                        hovering
                            and hoverColor
                            or baseColor,
                        false
                    )

                    return self
                end

                function object:SetHoverColor(color)
                    if typeof(color) == "Color3" then
                        hoverColor = color

                        if hovering then
                            applyButtonColor(
                                hoverColor,
                                false
                            )
                        end
                    end

                    return self
                end

                function object:GetBackgroundColors()
                    return baseColor, hoverColor
                end

                function object:SetTextColor(color)
                    if typeof(color) ~= "Color3" then
                        return self
                    end

                    if self.Label then
                        self.Label.TextColor3 = color
                    else
                        button.TextColor3 = color
                    end

                    return self
                end

                function object:SetIconColor(color)
                    if self.Icon
                        and typeof(color) == "Color3"
                    then
                        self.Icon.ImageColor3 = color
                    end

                    return self
                end

                return window:_registerBridgeControl(object, options)
            end

            function section:AddLabel(options)
                if type(options) == "string" then
                    options = { Text = options }
                else
                    options = options or {}
                end

                local height = options.Height or (options.Wrap and 44 or 28)
                local row = controlFrame(height)
                local label = new("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.fromScale(1, 1),
                    Font = options.Bold and Enum.Font.GothamMedium or Enum.Font.Gotham,
                    Text = tostring(options.Text or ""),
                    TextSize = options.TextSize or 10,
                    TextColor3 = options.Muted and theme.MutedText or theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextWrapped = options.Wrap == true,
                    RichText = options.RichText == true,
                    ZIndex = 17,
                }, row)

                local object = {
                    Instance = row,
                    Label = label,
                    Value = label.Text,
                }

                function object:SetText(text)
                    self.Value = tostring(text or "")
                    label.Text = self.Value
                    return self
                end

                function object:SetRichText(enabled)
                    label.RichText = enabled == true
                    return self
                end

                function object:SetHeight(nextHeight)
                    local value = tonumber(nextHeight) or height
                    value = math.max(16, value)
                    row.Size = UDim2.new(row.Size.X.Scale, row.Size.X.Offset, 0, value)
                    return self
                end

                return object
            end

            table.insert(tab.Sections, section)
            task.defer(updateSectionHeight)
            task.defer(relayout)
            return section
        end

        table.insert(self.Tabs, tab)

        self:_connect(button.MouseButton1Click, function()
            self:SelectTab(tab)
        end)

        if not self._activeTab then
            self:SelectTab(tab)
        end

        task.defer(function()
            self:_applyResponsive()
            relayout()
        end)

        return tab
    end

    function window:AddConfigSection(tabOrSection, options)
        options = options or {}

        local section = tabOrSection
        if type(section) == "table" and type(section.AddSection) == "function" then
            section = section:AddSection(options.Title or "Configs", {
                Span = options.Span or "full",
            })
        end

        if type(section) ~= "table" or type(section.AddInput) ~= "function" then
            return nil
        end

        local status = section:AddLabel({
            Text = fileApiAvailable()
                and "Configs save settings + UI size/position on this device."
                or "Config saving is not available in this executor.",
            Wrap = true,
            Muted = true,
            Height = 44,
        })

        local nameInput = section:AddInput({
            Text = options.NameText or "Config Name",
            Default = options.DefaultName or self._defaultConfigName,
            Placeholder = options.NamePlaceholder or "default",
        })

        local savedDropdown = section:AddDropdown({
            Text = options.ListText or "Saved Configs",
            Values = function()
                return self:ListConfigs()
            end,
            Placeholder = options.ListPlaceholder or "Choose saved config...",
            MaxVisibleItems = options.MaxVisibleItems or 6,
        })

        local overwriteToggle = section:AddToggle({
            Text = options.OverwriteText or "Overwrite Existing Save",
            Default = options.OverwriteDefault ~= false,
        })

        local autoLoadLabel = section:AddLabel({
            Text = "Autoload: checking...",
            Wrap = true,
            Muted = true,
            Height = 30,
        })

        local function selectedName()
            local typed = nameInput.Value
            local selected = savedDropdown.Value

            if trimText(typed) ~= "" then
                return sanitizeConfigName(typed)
            end

            if trimText(selected) ~= "" then
                return sanitizeConfigName(selected)
            end

            return self._defaultConfigName
        end

        local function updateAutoLoadLabel()
            local ok, nameOrError = self:GetAutoLoadConfig()

            if ok and nameOrError then
                autoLoadLabel:SetText("Autoload: " .. tostring(nameOrError))
            elseif ok then
                autoLoadLabel:SetText("Autoload: none")
            else
                autoLoadLabel:SetText("Autoload: " .. tostring(nameOrError))
            end
        end

        local function refreshList()
            if type(savedDropdown.Refresh) == "function" then
                savedDropdown:Refresh()
            end
            updateAutoLoadLabel()
        end

        local function setConfigStatus(text, tone)
            status:SetText(text)
            self:SetStatus(text, tone)
        end

        savedDropdown:OnChanged(function(value)
            if trimText(value) ~= "" then
                nameInput:SetValue(value, true)
            end
        end)

        section:AddButton({
            Text = options.SaveText or "Save Config",
            Icon = options.SaveIcon or "save",
            Callback = function()
                local ok, result =
                    self:SaveConfig(selectedName(), {
                        Overwrite = overwriteToggle.Value == true,
                    })

                if ok then
                    refreshList()
                    nameInput:SetValue(result, true)
                    savedDropdown:SetValue(result, true)
                    setConfigStatus(
                        "Saved config + UI layout: "
                            .. tostring(result),
                        "success"
                    )
                    safeCall(options.OnSaved, result)
                else
                    setConfigStatus(tostring(result), "danger")
                end
            end,
        })

        section:AddButton({
            Text = options.LoadText or "Load Config",
            Icon = options.LoadIcon or "folder-open",
            Callback = function()
                local name = selectedName()
                local ok, result =
                    self:LoadConfig(name, {
                        Silent = options.SilentLoad == true,
                    })

                if ok then
                    nameInput:SetValue(name, true)
                    savedDropdown:SetValue(name, true)
                    setConfigStatus(
                        "Loaded config + UI layout: "
                            .. tostring(name)
                            .. " ("
                            .. tostring(result)
                            .. " setting(s))",
                        "success"
                    )
                    safeCall(options.OnLoaded, name, result)
                else
                    setConfigStatus(tostring(result), "danger")
                end
            end,
        })

        section:AddButton({
            Text = options.AutoLoadText or "Set as Autoload",
            Icon = options.AutoLoadIcon or "play",
            Callback = function()
                local ok, result =
                    self:SetAutoLoadConfig(selectedName())

                if ok then
                    refreshList()
                    nameInput:SetValue(result, true)
                    savedDropdown:SetValue(result, true)
                    setConfigStatus(
                        "Autoload set: " .. tostring(result),
                        "success"
                    )
                    safeCall(options.OnAutoLoadSet, result)
                else
                    setConfigStatus(tostring(result), "danger")
                end
            end,
        })

        section:AddButton({
            Text = options.ClearAutoLoadText or "Clear Autoload",
            Icon = options.ClearAutoLoadIcon or "x-circle",
            Callback = function()
                local ok, result = self:ClearAutoLoadConfig()

                if ok then
                    refreshList()
                    setConfigStatus("Autoload cleared.", "warning")
                    safeCall(options.OnAutoLoadCleared)
                else
                    setConfigStatus(tostring(result), "danger")
                end
            end,
        })

        section:AddButton({
            Text = options.RefreshText or "Refresh List",
            Icon = options.RefreshIcon or "refresh-cw",
            Callback = function()
                refreshList()
                setConfigStatus("Config list refreshed.")
            end,
        })

        section:AddButton({
            Text = options.DeleteText or "Delete Config",
            Icon = options.DeleteIcon or "trash-2",
            Danger = true,
            Callback = function()
                local name = selectedName()
                local ok, result = self:DeleteConfig(name)

                if ok then
                    refreshList()
                    savedDropdown:SetValue("", true)
                    setConfigStatus(
                        "Deleted config: " .. tostring(result),
                        "warning"
                    )
                    safeCall(options.OnDeleted, result)
                else
                    setConfigStatus(tostring(result), "danger")
                end
            end,
        })

        updateAutoLoadLabel()

        return {
            Section = section,
            Status = status,
            NameInput = nameInput,
            SavedDropdown = savedDropdown,
            OverwriteToggle = overwriteToggle,
            AutoLoadLabel = autoLoadLabel,
            Refresh = refreshList,
        }
    end

    function window:AddConfigTab(name, icon, options)
        local tab = self:AddTab(name or "Config", icon or "settings")
        self:AddConfigSection(tab, options or {})
        return tab
    end

    function window:SelectTab(tabOrName)
        local selected = tabOrName
        if type(tabOrName) == "string" then
            for _, tab in ipairs(self.Tabs) do
                if tab.Name == tabOrName then
                    selected = tab
                    break
                end
            end
        end

        if type(selected) ~= "table" then
            return
        end

        self:_closeDropdown()

        for _, tab in ipairs(self.Tabs) do
            local active = tab == selected
            tab.Page.Visible = active
            tab.NavButton.BackgroundColor3 = active and theme.AccentSoft or theme.Surface
            tab.NavIndicator.Visible = active
            tab.NavStroke.Transparency = active and 0.35 or 1
            tab.NavGradient.Enabled = active
            if tab.NavIcon:IsA("ImageLabel") then
                tab.NavIcon.ImageColor3 =
                    active
                    and theme.Text
                    or theme.MutedText
            else
                tab.NavIcon.TextColor3 =
                    active
                    and theme.Text
                    or theme.MutedText
            end
            tab.NavLabel.TextColor3 = active and theme.Text or theme.MutedText
        end

        self._activeTab = selected
        task.defer(selected._relayout)
    end

    -- Dragging
    do
        local dragging = false
        local dragStart = Vector2.zero
        local startPos = Vector2.zero

        window:_connect(header.InputBegan, function(input)
            if window._minimized and input.UserInputType == Enum.UserInputType.Touch then
                -- still draggable
            end

            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                window:_closeDropdown()
                dragStart = input.Position
                startPos = Vector2.new(host.Position.X.Offset, host.Position.Y.Offset)
            end
        end)

        window:_connect(UserInputService.InputChanged, function(input)
            if not dragging then
                return
            end
            if input.UserInputType ~= Enum.UserInputType.MouseMovement
                and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            local delta = input.Position - dragStart
            local viewportSize = getViewport()
            local hostSize = host.AbsoluteSize
            local margin = 8
            local x = clamp(startPos.X + delta.X, margin, math.max(margin, viewportSize.X - hostSize.X - margin))
            local y = clamp(startPos.Y + delta.Y, margin, math.max(margin, viewportSize.Y - hostSize.Y - margin))
            host.Position = UDim2.fromOffset(x, y)
        end)

        window:_connect(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
    end

    -- Windows-style resizing: N/S/E/W + four corners.
    local resizeHandles = {}
    local function addResizeHandle(name, direction, position, size)
        local handle = new("Frame", {
            Name = name,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = position,
            Size = size,
            Active = true,
            ZIndex = 100,
        }, host)
        table.insert(resizeHandles, handle)

        local resizing = false
        local startMouse = Vector2.zero
        local startLeft, startTop, startRight, startBottom

        window:_connect(handle.InputBegan, function(input)
            if window._minimized then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                resizing = true
                window:_closeDropdown()
                startMouse = input.Position
                local pos = Vector2.new(host.Position.X.Offset, host.Position.Y.Offset)
                local sizeNow = Vector2.new(host.Size.X.Offset, host.Size.Y.Offset)
                startLeft = pos.X
                startTop = pos.Y
                startRight = pos.X + sizeNow.X
                startBottom = pos.Y + sizeNow.Y
            end
        end)

        window:_connect(UserInputService.InputChanged, function(input)
            if not resizing then
                return
            end
            if input.UserInputType ~= Enum.UserInputType.MouseMovement
                and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            local delta = input.Position - startMouse
            local left, top, right, bottom = startLeft, startTop, startRight, startBottom

            if direction:find("W") then left = startLeft + delta.X end
            if direction:find("E") then right = startRight + delta.X end
            if direction:find("N") then top = startTop + delta.Y end
            if direction:find("S") then bottom = startBottom + delta.Y end

            local viewportSize = getViewport()
            local margin = 8
            local effectiveMinW = math.min(window._minSize.X, math.max(240, viewportSize.X - margin * 2))
            local effectiveMinH = math.min(window._minSize.Y, math.max(180, viewportSize.Y - margin * 2))
            local effectiveMaxW = math.min(window._maxSize.X, viewportSize.X - margin * 2)
            local effectiveMaxH = math.min(window._maxSize.Y, viewportSize.Y - margin * 2)

            if direction:find("W") then
                local width = right - left
                if width < effectiveMinW then left = right - effectiveMinW end
                if width > effectiveMaxW then left = right - effectiveMaxW end
                left = math.max(margin, left)
            elseif direction:find("E") then
                local width = right - left
                if width < effectiveMinW then right = left + effectiveMinW end
                if width > effectiveMaxW then right = left + effectiveMaxW end
                right = math.min(viewportSize.X - margin, right)
            end

            if direction:find("N") then
                local height = bottom - top
                if height < effectiveMinH then top = bottom - effectiveMinH end
                if height > effectiveMaxH then top = bottom - effectiveMaxH end
                top = math.max(margin, top)
            elseif direction:find("S") then
                local height = bottom - top
                if height < effectiveMinH then bottom = top + effectiveMinH end
                if height > effectiveMaxH then bottom = top + effectiveMaxH end
                bottom = math.min(viewportSize.Y - margin, bottom)
            end

            -- Re-apply min constraints after screen-edge clamping.
            local width = right - left
            local height = bottom - top
            if width < effectiveMinW then
                if direction:find("W") then
                    left = right - effectiveMinW
                else
                    right = left + effectiveMinW
                end
            end
            if height < effectiveMinH then
                if direction:find("N") then
                    top = bottom - effectiveMinH
                else
                    bottom = top + effectiveMinH
                end
            end

            left = clamp(left, margin, viewportSize.X - margin - effectiveMinW)
            top = clamp(top, margin, viewportSize.Y - margin - effectiveMinH)
            right = clamp(right, left + effectiveMinW, viewportSize.X - margin)
            bottom = clamp(bottom, top + effectiveMinH, viewportSize.Y - margin)

            host.Position = UDim2.fromOffset(math.floor(left), math.floor(top))
            host.Size = UDim2.fromOffset(math.floor(right - left), math.floor(bottom - top))
            window._savedSize = Vector2.new(host.Size.X.Offset, host.Size.Y.Offset)
        end)

        window:_connect(UserInputService.InputEnded, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                resizing = false
            end
        end)
    end

    local edge = 7
    local cornerSize = 16
    addResizeHandle("ResizeN", "N", UDim2.fromOffset(cornerSize, 0), UDim2.new(1, -cornerSize * 2, 0, edge))
    addResizeHandle("ResizeS", "S", UDim2.new(0, cornerSize, 1, -edge), UDim2.new(1, -cornerSize * 2, 0, edge))
    addResizeHandle("ResizeW", "W", UDim2.fromOffset(0, cornerSize), UDim2.new(0, edge, 1, -cornerSize * 2))
    addResizeHandle("ResizeE", "E", UDim2.new(1, -edge, 0, cornerSize), UDim2.new(0, edge, 1, -cornerSize * 2))
    addResizeHandle("ResizeNW", "NW", UDim2.fromOffset(0, 0), UDim2.fromOffset(cornerSize, cornerSize))
    addResizeHandle("ResizeNE", "NE", UDim2.new(1, -cornerSize, 0, 0), UDim2.fromOffset(cornerSize, cornerSize))
    addResizeHandle("ResizeSW", "SW", UDim2.new(0, 0, 1, -cornerSize), UDim2.fromOffset(cornerSize, cornerSize))
    addResizeHandle("ResizeSE", "SE", UDim2.new(1, -cornerSize, 1, -cornerSize), UDim2.fromOffset(cornerSize, cornerSize))

    function window:SetMinimized(value)
        value = value == true
        if self._minimized == value then
            return
        end

        self:_closeDropdown()
        self._minimized = value
        applyHeaderLayout()

        if value then
            self._savedSize = Vector2.new(host.Size.X.Offset, host.Size.Y.Offset)
            headerBottomFill.Visible = false
            body.Visible = false
            statusBar.Visible = false
            for _, handle in ipairs(resizeHandles) do
                handle.Active = false
            end
            setImageIcon(minimizeIcon, "maximize-2")
            local vp = getViewport()
            local minimizedWidth = math.min(math.max(300, math.min(host.Size.X.Offset, 620)), math.max(280, vp.X - 16))
            -- Temporarily allow header-only height while minimized.
            sizeConstraint.MinSize = Vector2.new(math.min(sizeConstraint.MinSize.X, minimizedWidth), 60)
            TweenService:Create(host, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
                Size = UDim2.fromOffset(minimizedWidth, 60),
            }):Play()
        else
            headerBottomFill.Visible = true
            body.Visible = true
            statusBar.Visible = true
            for _, handle in ipairs(resizeHandles) do
                handle.Active = true
            end
            setImageIcon(minimizeIcon, "minus")
            updateSizeConstraint()
            local restore = self._savedSize or startSize
            local viewportSize = getViewport()
            restore = Vector2.new(
                math.min(restore.X, viewportSize.X - 16),
                math.min(restore.Y, viewportSize.Y - 16)
            )
            TweenService:Create(host, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
                Size = UDim2.fromOffset(restore.X, restore.Y),
            }):Play()
            task.defer(function()
                self:_applyResponsive()
            end)
        end
    end

    function window:SetVisible(value)
        local hidden = not (value == true)
        if self._hidden == hidden then
            host.Visible = not self._hidden
            launcherButton.Visible = self._launcherEnabled and self._hidden
            syncLauncherShadow()
            return
        end

        self._hidden = hidden
        host.Visible = not self._hidden
        launcherButton.Visible = self._launcherEnabled and self._hidden
        syncLauncherShadow()

        if self._hidden then
            self:_closeDropdown()
        else
            task.defer(function()
                self:_applyResponsive()
            end)
        end
    end

    function window:IsVisible()
        return not self._hidden
    end

    function window:GetToggleKey()
        return self._toggleKey
    end

    function window:SetToggleKey(keyCode)
        keyCode = normalizeKeyCode(keyCode)
        if self._toggleKey == keyCode then
            return self
        end

        self._toggleKey = keyCode
        for _, fn in ipairs(self._toggleKeyListeners) do
            safeCall(fn, keyCode)
        end
        return self
    end

    function window:OnToggleKeyChanged(fn)
        if type(fn) == "function" then
            table.insert(self._toggleKeyListeners, fn)
        end
        return self
    end

    function window:Toggle()
        self:SetVisible(self._hidden)
    end

    function window:Destroy()
        if self._destroyed then
            return
        end
        self._destroyed = true
        if self._bridgeRegistry
            and self._bridgeRegistry.windows[self._bridgeNamespace] == self then
            self._bridgeRegistry.windows[self._bridgeNamespace] = nil
        end
        if self._endSliderDrag then self._endSliderDrag() end
        self:_closeDropdown()
        for _, connection in ipairs(self._connections) do
            pcall(function()
                connection:Disconnect()
            end)
        end
        self._connections = {}
        if gui then
            gui:Destroy()
        end
    end

    if showMinimizeButton then
        window:_connect(minimizeButton.MouseButton1Click, function()
            window:SetMinimized(not window._minimized)
        end)
    end

    if showCloseButton then
        window:_connect(closeButton.MouseButton1Click, function()
            if window._closeBehavior == "destroy" then
                window:Destroy()
            else
                window:SetVisible(false)
            end
        end)
    end

    window:_connect(launcherButton.MouseButton1Click, function()
        if window._launcherWasDragged and window._launcherWasDragged() then
            return
        end
        window:SetVisible(true)
    end)

    window:_connect(host:GetPropertyChangedSignal("AbsoluteSize"), function()
        task.defer(function()
            window:_applyResponsive()
        end)
    end)

    window:_connect(UserInputService.InputBegan, function(input)
        if window._destroyed or window._keybindCapture then
            return
        end
        if window._toggleKey and input.KeyCode == window._toggleKey then
            window:Toggle()
        end
    end)

    if workspace.CurrentCamera then
        window:_connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
            updateSizeConstraint()
            local vp = getViewport()
            local sizeNow = host.AbsoluteSize
            local newWidth = math.min(sizeNow.X, math.max(280, vp.X - 16))
            local newHeight = math.min(sizeNow.Y, math.max(200, vp.Y - 16))
            host.Size = UDim2.fromOffset(newWidth, newHeight)

            local pos = Vector2.new(host.Position.X.Offset, host.Position.Y.Offset)
            host.Position = UDim2.fromOffset(
                clamp(pos.X, 8, math.max(8, vp.X - newWidth - 8)),
                clamp(pos.Y, 8, math.max(8, vp.Y - newHeight - 8))
            )
            if window._clampLauncherToViewport then
                window._clampLauncherToViewport()
            end
            window:_closeDropdown()
            window:_applyResponsive()
        end)
    end

    task.spawn(function()
        KiraUI:PreloadIcons({
            "chevron-down",
            "chevron-right",
            "x",
            "minus",
            "maximize-2",
            "settings",
        })
    end)

    window:_applyResponsive()
    if window._bridgeEnabled then
        local env = _G
        if type(getgenv) == "function" then
            local ok, result = pcall(getgenv)
            if ok and type(result) == "table" then env = result end
        end
        local registry = env.KiraUIBridge
        if registry == nil then
            registry = {
                signature = "KiraUI.LocalBridge.v1",
                windows = {},
            }
            function registry:ListWindows()
                local names = {}
                for namespace, running in pairs(self.windows) do
                    if not running._destroyed then
                        names[#names + 1] = namespace
                    end
                end
                table.sort(names)
                return names
            end
            function registry:List(namespace)
                local running = self.windows[tostring(namespace)]
                if not running or running._destroyed then
                    return false, "Window not available"
                end
                return true, running:ListBridgeControls()
            end
            function registry:Get(namespace, id)
                local running = self.windows[tostring(namespace)]
                if not running or running._destroyed then
                    return false, "Window not available"
                end
                return running:GetBridgeControl(id)
            end
            function registry:Set(namespace, id, value)
                local running = self.windows[tostring(namespace)]
                if not running or running._destroyed then
                    return false, "Window not available"
                end
                return running:SetBridgeControl(id, value)
            end
            function registry:Toggle(namespace, id, enabled)
                local ok, control = self:Get(namespace, id)
                if not ok then return false, control end
                if control.kind ~= "toggle" then
                    return false, "Not a toggle"
                end
                if enabled == nil then enabled = not control.value end
                return self:Set(namespace, id, enabled)
            end
            function registry:Invoke(namespace, id)
                local running = self.windows[tostring(namespace)]
                if not running or running._destroyed then
                    return false, "Window not available"
                end
                return running:InvokeBridgeControl(id)
            end
            function registry:Execute(command)
                if type(command) ~= "table" then
                    return false, "Command must be table"
                end
                local action = tostring(command.action or "")
                if action == "windows" then return true, self:ListWindows() end
                if action == "list" then return self:List(command.window) end
                if action == "get" then return self:Get(command.window, command.id) end
                if action == "set" then return self:Set(command.window, command.id, command.value) end
                if action == "toggle" then
                    return self:Toggle(command.window, command.id, command.value)
                end
                if action == "invoke" then
                    return self:Invoke(command.window, command.id)
                end
                return false, "Unknown action"
            end
            env.KiraUIBridge = registry
        end
        if registry.signature == "KiraUI.LocalBridge.v1" then
            local prior = registry.windows[window._bridgeNamespace]
            if prior and prior ~= window and not prior._destroyed then
                if prior.Gui.Name == window.Gui.Name then
                    prior:Destroy()
                else
                    warn("[KiraUI Bridge] Namespace already belongs to an active window; choose a unique BridgeNamespace")
                    return window
                end
            end
            registry.windows[window._bridgeNamespace] = window
            window._bridgeRegistry = registry
        else
            warn("[KiraUI Bridge] Registry name conflict; bridge not exposed")
        end
    end
    return window
end

return KiraUI

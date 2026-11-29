# KiraUI Bridge Control API (v0.6.20)

KiraUI provides a small **opt-in local control registry** so existing Roblox
Bridge/executor tools can inspect and change UI controls by stable IDs. This is
not an MCP server and does **not** create a network listener, HTTP endpoint,
remote access service, or a new script executor.

## Activate

```lua
local window = KiraUI:CreateWindow({
    Title = "Kira Script",
    SingletonName = "SailorPieceKiraUI",
    BridgeEnabled = true,
    BridgeNamespace = "SailorPieceKiraUI",
})

local tab = window:AddTab("Farm", "settings")
local section = tab:AddSection("Automation")

local farm = section:AddToggle({
    Text = "Mob Farm",
    Flag = "MobFarm",
    Default = false,
    Callback = function(on)
        -- Existing gameplay logic receives the same callback as a UI click.
    end,
})
local mobs = section:AddMultiSelect({
    Text = "Targets",
    Flag = "SelectedMob",
    Values = {"FrostRogue", "SnowBoss"},
    Default = {FrostRogue = true},
})
```

Only windows with `BridgeEnabled = true` register. Value controls need
`Flag`, `ConfigKey`, `SaveKey`, or `BridgeId`. `BridgeNamespace`
distinguishes multiple windows from different games/scripts. No change is
required for apps that do not use this feature.

## Commands from an existing Lua Bridge session

Execute these snippets with the installed Bridge's Lua evaluation command:

```lua
local api = getgenv().KiraUIBridge
local ns = "SailorPieceKiraUI"
local windows = api:ListWindows()              -- {"SailorPieceKiraUI", ...}
local ok, controls = api:List(ns)               -- [{id, name, kind, writable, value}, ...]
local ok, info = api:Get(ns, "MobFarm")
local ok, info = api:Set(ns, "MobFarm", true)   -- invokes the original callback
local ok, info = api:Toggle(ns, "MobFarm")      -- invert current toggle
local ok, info = api:Set(ns, "SelectedMob", {FrostRogue = true, SnowBoss = false})
local ok, info = api:Get(ns, "SelectedMob")      -- ordered array view
local isSelected = mobs:IsSelected("FrostRogue") -- cached O(1) lookup
```

For a single structured command (friendly to CLI/agent tools):

```lua
local ok, result = getgenv().KiraUIBridge:Execute({
    action = "set",  -- windows | list | get | set | toggle | invoke
    window = "SailorPieceKiraUI",
    id = "MobFarm",
    value = false,
})
return game:GetService("HttpService"):JSONEncode({ok = ok, result = result})
```

### Ready-to-use CLI on KIRAA

The accompanying `tools/kiraui_bridge_cli.py` calls the existing
`C:\Projects\kira-debug-bridge\kira-debug.cmd`, with allowlisted operations:

```powershell
cd C:\Projects\KiraUI
python tools/kiraui_bridge_cli.py windows
python tools/kiraui_bridge_cli.py list --window SailorPieceKiraUI
python tools/kiraui_bridge_cli.py get --window SailorPieceKiraUI --id MobFarm
python tools/kiraui_bridge_cli.py set --window SailorPieceKiraUI --id MobFarm --value true
python tools/kiraui_bridge_cli.py toggle --window SailorPieceKiraUI --id MobFarm
python tools/kiraui_bridge_cli.py set --window SailorPieceKiraUI --id MobFarm --value false
```

For MultiSelect, `--value` takes JSON, e.g.
`{"FrostRogue":true,"SnowBoss":false}`. Quote JSON according to your shell.
The CLI handles JSON escaping before passing the command to Luau, and
displays the `ok/result` response as JSON. Use `--bridge` if the Bridge
installation is elsewhere. The command works only while the Roblox
client and opted-in KiraUI window are active; it does not persist any
background job or create an additional MCP service.

The Bridge API only changes registered controls. Each `Set` calls that
control's ordinary `:SetValue(..., false)`, so the existing callback
and `:OnChanged()` handlers still run. Values are copied for read-only
snapshots; changing a returned value does not alter the control.

### MultiSelect representation

- UI `object.Value` and callbacks still use the existing **ordered array**.
- `SetValue` accepts both ordered arrays and dictionaries such as
  `{FrostRogue = true}`.
- `IsSelected(name)` reads a maintained boolean lookup table in expected
  O(1) time instead of rebuilding/iterating selections.
- `GetSelectedSet()` returns a *copy* of the boolean lookup. It costs O(n)
  only when explicitly requested; do not call it every frame.
- Set values by `:SetValue()`, not by mutating `object.Value` in place.
- Both the ordinary MultiSelect and Craft Catalog selection controls use a
  persistent lookup index.

### Guardrails and lifecycle

- Unknown windows/IDs, malformed values, and controls with
  `BridgeWritable = false` are rejected.
- Buttons are **not** callable by default. A script must explicitly set
  `BridgeId`, `BridgeType = "button"`, and `BridgeAction = true`.
- `Destroy()` unregisters a window; subsequent Bridge calls return
  `Window not available`. New windows with the same namespace replace the
  earlier registration.
- This API is a local control surface, not a safety boundary against a
  third-party executor already capable of running arbitrary Lua.
- Existing GUI interactions, config profiles, and callback semantics remain
  unchanged.

For Sailor Piece, `kiratestscript.lua` opts into namespace
`SailorPieceKiraUI` and explicitly exposes the `DestroyScript` button.
The script must be **reloaded after updating KiraUI**; modifying a library on
GitHub does not hot-replace a library object already running in memory.

-- Source-level unit test: exact production array/dictionary normalization.
local f = assert(io.open("KiraUI.lua", "r"))
local src = f:read("*a"); f:close()
local snippet = assert(src:match("(local function normalizeSelectedValues%b().-)\n%-%- Shared menu row"))
local helpers = assert(load(snippet .. "\nreturn normalizeSelectedValues, selectedLookup, copySelectedLookup", "selection", "t", _G))
local normalize, lookup, copy = helpers()

local original = normalize({Delta=true, Alpha=true, Gamma=false})
assert(#original==2 and original[1]=="Alpha" and original[2]=="Delta")
local mixed = normalize({"Beta", "Alpha", "Beta", Delta=true, Alpha=true})
assert(#mixed==3 and mixed[1]=="Beta" and mixed[2]=="Alpha" and mixed[3]=="Delta")
local cached = lookup(mixed)
for i=1,10000 do
    assert(cached.Alpha and cached.Beta and cached.Delta and not cached.Gamma)
end
local safeCopy = copy(cached)
safeCopy.Beta = nil
assert(cached.Beta == true)
assert(#normalize(nil)==0 and #normalize({})==0)
assert(#normalize("Single")==1 and normalize("Single")[1]=="Single")

local mainMulti = assert(src:match("(function section:AddMultiSelect%b().-)\n            function section:AddKeybind"))
local isSelected = assert(mainMulti:match("(function object:IsSelected%b().-)\n                function object:GetSelectedSet"))
assert(isSelected:find("selectedSet[", 1, true))
assert(not isSelected:find("rebuildSet", 1, true))
assert(not isSelected:find("ipairs", 1, true))
assert(mainMulti:find("selectedSet = selectedLookup(nextValues)", 1, true))

local passive = assert(src:match("(function section:AddCraftCatalog%b().-)\n            function section:AddButton"))
assert(passive:find("chosenLookup = selectedLookup(nextValues)", 1, true))
print("PASS indexed selection: dictionaries, arrays, mixed input, defensive copy, constant-time lookup")

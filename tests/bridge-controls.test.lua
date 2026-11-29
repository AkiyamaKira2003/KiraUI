local f = assert(io.open("KiraUI.lua","r"))
local src=f:read("*a"); f:close()
local code=assert(src:match("(function window:_registerBridgeControl%b().-)\n    function window:_maybeRegisterConfig"))
local function plain(value)
    if type(value) ~= "table" then return value end
    local result={}
    for k,v in pairs(value) do result[k]=plain(v) end
    return result
end
local window={
    _bridgeEnabled=true, _bridgeItems={}, _bridgeOrder={},
    _getConfigFlag=function(_,opts) return opts.Flag end,
}
local env=setmetatable({
    window=window, trimText=function(value) return tostring(value or "") end,
    encodeConfigValue=plain,
}, {__index=_G})
assert(load(code, "bridge", "t", env))()
local count=0
local bool={
    Value=false,
    SetValue=function(self,value,silent)
        assert(silent==false)
        if self.Value ~= value then count=count+1 end
        self.Value=value
    end,
}
window:_registerBridgeControl(bool, {Flag="AutoFarm",Text="Auto Farm"})
local ok,item=window:GetBridgeControl("AutoFarm")
assert(ok and item.kind=="toggle" and item.value==false)
ok,item=window:SetBridgeControl("AutoFarm",true)
assert(ok and item.value==true and count==1 and bool.Value)
assert(window:SetBridgeControl("AutoFarm","yes")==false)
assert(window:SetBridgeControl("does-not-exist",true)==false)
assert(window:SetBridgeControl("AutoFarm",false)==true and bool.Value==false)
assert(count==2)

local values={Value={"Alpha"}, SetValue=function(self,v) self.Value=v end}
window:_registerBridgeControl(values, {Flag="Targets",BridgeType="multi",Save=false})
assert(window:SetBridgeControl("Targets",{Gamma=true,Alpha=true})==true)
local _,selected=window:GetBridgeControl("Targets")
assert(selected.kind=="multi" and selected.value.Gamma and selected.value.Alpha)
selected.value.Gamma=false
assert(values.Value.Gamma==true)
assert(window:SetBridgeControl("Targets","Gamma")==false)

local dangerous={Value=true,SetValue=function() error("should not be called") end}
window:_registerBridgeControl(dangerous,{Flag="Irreversible",BridgeWritable=false})
assert(window:SetBridgeControl("Irreversible",false)==false)

local actions=0
window:_registerBridgeControl({},{BridgeId="destroy",BridgeType="button",BridgeAction=true,
    Callback=function() actions=actions+1; return "ok" end})
window:_registerBridgeControl({},{BridgeId="hidden",BridgeType="button",BridgeAction=false,
    Callback=function() error("never call") end})
assert(window:InvokeBridgeControl("hidden")==false)
local _,hidden=window:GetBridgeControl("hidden")
assert(hidden.writable==false)
local done,result=window:InvokeBridgeControl("destroy")
assert(done and result=="ok" and actions==1)
assert(#window:ListBridgeControls()==5)
window._destroyed=true
assert(window:SetBridgeControl("AutoFarm",true)==false)
assert(#window:ListBridgeControls()==0)
print("PASS bridge control registry: list/get/set/toggle validation, snapshots, opt-in actions, destroy")

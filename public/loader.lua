local function launch(neoperroFlowAuthKey,inputConfig,inputEnvironment)
local neoperroFlowAuthStable=type(_G)=='table' and _G
local handoff=neoperroFlowAuthStable and neoperroFlowAuthStable.__neoperroFlowAuthHandoffV1
if neoperroFlowAuthKey~=nil and type(inputConfig)~='table' and type(handoff)=='table' and handoff.Pending and not handoff.Claimed
    and handoff.Owner==coroutine.running()then
    return loadstring(game:HttpGet('https://flowauth.net/v1/loaders/56265b6f33860b070090db29d343e59a.lua'))(neoperroFlowAuthKey or handoff.Key)
end
local neoperroFlowAuthEnvironment=inputEnvironment
if type(neoperroFlowAuthEnvironment)~='table' and type(getgenv)=='function'then
    local ok,value=pcall(getgenv)
    if ok and type(value)=='table'then neoperroFlowAuthEnvironment=value end
end
if type(neoperroFlowAuthEnvironment)~='table'then
    neoperroFlowAuthEnvironment=type(_G)=='table' and _G or type(shared)=='table' and shared or {}
end
if neoperroFlowAuthKey==nil then neoperroFlowAuthKey=script_key or neoperroFlowAuthEnvironment.script_key end
if type(inputConfig)~='table'then inputConfig=neoperroFlowAuthEnvironment.neoperro end
if type(inputConfig)~='table'then inputConfig=neoperro end
if type(inputConfig)~='table' and type(_G)=='table'then inputConfig=_G.neoperro end
if type(inputConfig)~='table' and type(shared)=='table'then inputConfig=shared.neoperro end
assert(type(inputConfig)=='table',
    '[neoperro] Configuration unavailable. This executor must share getgenv() writes with loaded scripts.')
neoperroFlowAuthEnvironment.neoperro=inputConfig
neoperroFlowAuthEnvironment.script_key=neoperroFlowAuthKey

local neoperroFlowAuthStable=type(_G)=='table' and _G or neoperroFlowAuthEnvironment
local neoperroFlowAuthHandoffKey='__neoperroFlowAuthHandoffV1'
local neoperroFlowAuthPrevious=neoperroFlowAuthStable[neoperroFlowAuthHandoffKey]
if type(neoperroFlowAuthPrevious)=='table' and neoperroFlowAuthPrevious.Pending
    and type(neoperroFlowAuthPrevious.Owner)=='thread'then
    local ok,status=pcall(coroutine.status,neoperroFlowAuthPrevious.Owner)
    assert(not(ok and status~='dead'),'[neoperro] FlowAuth startup is already in progress.')
end
if type(neoperroFlowAuthPrevious)=='table'then
    neoperroFlowAuthPrevious.Config,neoperroFlowAuthPrevious.Environment,neoperroFlowAuthPrevious.Key=nil,nil,nil
    neoperroFlowAuthPrevious.Owner,neoperroFlowAuthPrevious.Pending=nil,false
end
neoperroFlowAuthStable[neoperroFlowAuthHandoffKey]=nil
local neoperroFlowAuthActive=neoperroFlowAuthStable.__neoperroRuntimeV1
    or neoperroFlowAuthEnvironment.__neoperroRuntimeV1
local neoperroFlowAuthSession=neoperroFlowAuthStable.__neoperroFlowAuthSessionV1
local neoperroFlowAuthMatch=false
if type(neoperroFlowAuthSession)=='table' and neoperroFlowAuthSession.Runtime==neoperroFlowAuthActive
    and type(neoperroFlowAuthSession.MatchesKey)=='function'then
    local ok,matched=pcall(neoperroFlowAuthSession.MatchesKey,neoperroFlowAuthKey)
    neoperroFlowAuthMatch=ok and matched==true
end
if neoperroFlowAuthMatch and type(neoperroFlowAuthActive)=='table' and neoperroFlowAuthActive.Alive
    and neoperroFlowAuthActive.Version=='3.2.28'
    and neoperroFlowAuthActive.Distribution=='FlowAuth'
    and type(neoperroFlowAuthActive.ApplyConfig)=='function'then
    neoperroFlowAuthActive:ApplyConfig(neoperroFlowAuthEnvironment.neoperro)
    return neoperroFlowAuthActive
end

local neoperroFlowAuthHandoff={Config=neoperroFlowAuthEnvironment.neoperro,
    Environment=neoperroFlowAuthEnvironment,Key=neoperroFlowAuthKey,
    Owner=coroutine.running(),Pending=true,Claimed=false}
neoperroFlowAuthStable[neoperroFlowAuthHandoffKey]=neoperroFlowAuthHandoff
local neoperroFlowAuthOk,neoperroFlowAuthResult=pcall(function()
    local source=game:HttpGet('https://flowauth.net/v1/loaders/56265b6f33860b070090db29d343e59a.lua')
    local program,reason=loadstring(source,'@neoperro-flowauth-loader')
    assert(type(program)=='function',reason or '[neoperro] FlowAuth loader could not compile.')
    return program(neoperroFlowAuthKey)
end)
if neoperroFlowAuthStable[neoperroFlowAuthHandoffKey]==neoperroFlowAuthHandoff then
    neoperroFlowAuthStable[neoperroFlowAuthHandoffKey]=nil
end
neoperroFlowAuthHandoff.Config,neoperroFlowAuthHandoff.Environment,neoperroFlowAuthHandoff.Key=nil,nil,nil
neoperroFlowAuthHandoff.Owner,neoperroFlowAuthHandoff.Pending=nil,false
neoperroFlowAuthKey=nil
if not neoperroFlowAuthOk then error(neoperroFlowAuthResult,0)end
return neoperroFlowAuthStable.__neoperroRuntimeV1 or neoperroFlowAuthResult

end
if type(_G)=='table'then _G.NeoperroLoader={['3.2.28']=launch}end
return launch(...)

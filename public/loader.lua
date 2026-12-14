local environment = _G
if type(getgenv)=='function'then
    local ok,value=pcall(getgenv)
    if ok and type(value)=='table'then environment=value end
end
assert(type(environment)=='table','[neoperro] Executor environment unavailable.')
local stable=type(_G)=='table'and _G or environment
local scopes={environment}
if stable~=environment then scopes[#scopes+1]=stable end
if type(shared)=='table'and shared~=environment and shared~=stable then scopes[#scopes+1]=shared end
local function publish(key,value)
    for _,scope in ipairs(scopes)do scope[key]=value end
end
local function clearOwned(key,value)
    for _,scope in ipairs(scopes)do if scope[key]==value then scope[key]=nil end end
end
local function liveRuntime(value)
    return type(value)=='table'and value.Alive==true and value.Distribution=='FlowAuth'
        and type(value.ApplyConfig)=='function'
end
local recordKeys={'__neoperroLoaderAuthorizationV1','__neoperroFlowAuthSessionV1'}
local function activeRuntime()
    for _,scope in ipairs(scopes)do
        local value=scope.__neoperroRuntimeV1
        if liveRuntime(value)then return value end
    end
    for _,scope in ipairs(scopes)do
        for _,key in ipairs(recordKeys)do
            local record=scope[key]
            if type(record)=='table'and liveRuntime(record.Runtime)then return record.Runtime end
        end
    end
end
if type(environment.neoperro)~='table'then
    for _,scope in ipairs(scopes)do
        if type(scope.neoperro)=='table'then environment.neoperro=scope.neoperro;break end
    end
end
local connectionKey,forceReload=...
if type(connectionKey)~='string'then connectionKey=script_key or environment.script_key end
assert(type(environment.neoperro)=='table','[neoperro] Put your table above the loader.')
assert(type(connectionKey)=='string'and #connectionKey>0,'[neoperro] Put script_key above your table.')
local function clearKeyGlobals()
    script_key=nil
    for _,scope in ipairs(scopes)do
        if scope.script_key==connectionKey then scope.script_key=nil end
    end
end
local function matches(record,candidate)
    if type(record)~='table'or record.Runtime~=candidate or type(record.MatchesKey)~='function'then return false end
    local ok,accepted=pcall(record.MatchesKey,connectionKey)
    return ok and accepted==true
end
local function authenticatedRuntime()
    for _,scope in ipairs(scopes)do
        for _,key in ipairs(recordKeys)do
            local record=scope[key]
            local candidate=type(record)=='table'and record.Runtime
            if liveRuntime(candidate)and matches(record,candidate)then return candidate end
        end
    end
end
local handoffKey='__neoperroFlowAuthHandoffV1'
for _,scope in ipairs(scopes)do
    local pending=scope[handoffKey]
    if type(pending)=='table'and pending.Pending then
        local expires=pending.ExpiresAt
        local live=type(expires)=='number'and os.clock()<=expires
        if expires==nil and type(pending.Owner)=='thread'then
            local ok,status=pcall(coroutine.status,pending.Owner)
            live=ok and status~='dead'
        end
        if live then
            local ok,same=false,false
            if type(pending.MatchesKey)=='function'then ok,same=pcall(pending.MatchesKey,connectionKey)
            else ok,same=true,pending.Key==connectionKey end
            assert(ok and same==true,'[neoperro] Another FlowAuth startup is in progress.')
            pending.Config=environment.neoperro
            local candidate=activeRuntime()
            if liveRuntime(candidate)and candidate~=pending.PreviousRuntime and type(pending.Register)=='function'then
                pending.Register(candidate)
                clearKeyGlobals()
                return candidate
            end
            clearKeyGlobals()
            print('[neoperro] Settings queued for the current startup; authentication was not restarted.')
            return candidate
        end
        if type(pending.Cancel)=='function'then pcall(pending.Cancel)end
        clearOwned(handoffKey,pending)
    end
end
local pendingConnection = environment.__neoperroPanelToken
environment.__neoperroPanelToken = nil
local launch = {}
environment.__neoperroPanelLaunch = launch
local function connectPanel()
    local settings = environment.neoperro
    local previous = environment.__neoperroPanelBridge
    local runtime = activeRuntime()
    local builtInPanel = type(runtime) == 'table' and runtime.Alive and runtime.PanelAlwaysConnect == true
        and type(runtime.RefreshPanel) == 'function'
    if type(settings) ~= 'table' or not builtInPanel and settings['Web connect'] ~= true then
        connectionKey = nil
        pendingConnection = nil
        if type(previous) == 'table' and type(previous.Stop) == 'function' then previous:Stop() end
        return
    end
    if type(previous) == 'table' and previous.Alive and not pendingConnection
        and (previous.Status ~= 'reconnecting' or type(connectionKey) ~= 'string') then
        connectionKey = nil
        return
    end
    local token = pendingConnection
    pendingConnection = nil
    task.defer(function()
        local problem = 'Could not start the dashboard connector. Run the key and loader again.'
        local ok = pcall(function()
            if environment.__neoperroPanelLaunch ~= launch then return end
            if type(token) ~= 'string' or #token <= 80 or #token >= 400 then
                local send
                for _, candidate in pairs({request, http_request, type(http) == 'table' and http.request,
                    type(syn) == 'table' and syn.request, type(fluxus) == 'table' and fluxus.request}) do
                    if type(candidate) == 'function' then send = candidate; break end
                end
                problem = 'Automatic pairing needs executor HTTP request support and your linked script key.'
                assert(type(send) == 'function' and type(connectionKey) == 'string')
                local http = game:GetService('HttpService')
                local body = http:JSONEncode({key = connectionKey})
                connectionKey = nil
                problem = 'The automatic pairing request failed. Check your connection and rerun the loader.'
                local reply = send({Url = 'https://www.fosternya.xyz/api/panel?action=runtime-connect', Method = 'POST',
                    Headers = {['Content-Type'] = 'application/json'}, Body = body})
                body = nil
                local status = type(reply) == 'table' and tonumber(reply.StatusCode or reply.Status or reply.status_code or reply.status)
                if status and status % 1 == 0 and status >= 100 and status <= 599 then
                    problem = 'Automatic pairing failed (HTTP ' .. status .. '). Sign in with the Discord account linked to this key and rerun the loader.'
                    if status == 429 then problem = 'Automatic pairing is rate limited. Wait one minute and rerun the loader.' end
                end
                if status == 400 or status == 401 or status == 403 then
                    local responseBody = reply.Body or reply.body
                    local decoded, result
                    if type(responseBody) == 'string' and #responseBody < 2048 then
                        decoded, result = pcall(http.JSONDecode, http, responseBody)
                    end
                    local code = decoded and type(result) == 'table' and result.code
                    if code == 'key-rejected' then
                        problem = 'The dashboard rejected your script key. Check that it is active and matches your linked key.'
                    elseif code == 'key-unlinked' then
                        problem = 'Link your script key to your Discord account in the dashboard.'
                    elseif code == 'session-unavailable' or code == 'connection-disabled' or status == 401 then
                        problem = 'No active dashboard session for this key. Sign in again and rerun the loader.'
                    end
                end
                assert(status == 200)
                local responseBody = reply.Body or reply.body
                assert(type(responseBody) == 'string' and #responseBody < 2048)
                local data = http:JSONDecode(responseBody)
                token = data.token
                assert(type(token) == 'string' and #token > 80 and #token < 400)
            end
            if environment.__neoperroPanelLaunch ~= launch then return end
            problem = 'Could not start the dashboard connector. Run the key and loader again.'
            if builtInPanel and activeRuntime() == runtime and runtime.Alive then
                environment.__neoperroPanelToken = token
                local started, bridge = pcall(runtime.RefreshPanel, runtime)
                if started and type(bridge) == 'table' and bridge.Alive then return end
            end
            local source = game:HttpGet('https://raw.githubusercontent.com/kasztingers11-lang/Neoperro/main/connect.lua')
            if environment.__neoperroPanelLaunch ~= launch then return end
            local active = activeRuntime()
            if active ~= runtime or type(active) ~= 'table' or not active.Alive then return end
            local connector = loadstring(source, '@neoperro-panel')
            assert(type(connector) == 'function')
            environment.__neoperroPanelToken = token
            connector()
        end)
        if environment.__neoperroPanelToken == token then environment.__neoperroPanelToken = nil end
        token = nil
        connectionKey = nil
        if not ok and environment.__neoperroPanelLaunch == launch then warn('[neoperro] ' .. problem) end
    end)
end
local runtime=authenticatedRuntime()
if runtime and not forceReload then
    publish('__neoperroRuntimeV1',runtime)
    clearKeyGlobals()
    local result=runtime:ApplyConfig(environment.neoperro)
    if type(runtime.RefreshModDetect)=='function'then runtime:RefreshModDetect(true)end
    print('[neoperro] Settings updated without restarting.')
    connectPanel()
    return result
end

local authKey=connectionKey
local previousRuntime=activeRuntime()
local handoff={Config=environment.neoperro,Environment=environment,Key=authKey,
    Owner=coroutine.running(),Pending=true,Claimed=false,AllowAsync=true,
    ExpiresAt=os.clock()+60,PreviousRuntime=previousRuntime}
local registered
local function ownsHandoff()
    for _,scope in ipairs(scopes)do if scope[handoffKey]==handoff then return true end end
    return false
end
local function releaseHandoff()
    clearOwned(handoffKey,handoff)
    handoff.Pending=false
    handoff.Config,handoff.Environment,handoff.Key,handoff.Owner=nil,nil,nil,nil
    handoff.Register,handoff.MatchesKey,handoff.Cancel=nil,nil,nil
    authKey=nil
end
handoff.MatchesKey=function(candidate)return authKey~=nil and candidate==authKey end
handoff.Cancel=releaseHandoff
handoff.Register=function(loaded)
    if registered==loaded then return loaded end
    assert(ownsHandoff()and handoff.Pending and authKey~=nil and os.clock()<=handoff.ExpiresAt,
        '[neoperro] This FlowAuth startup was superseded or expired.')
    assert(liveRuntime(loaded),'[neoperro] FlowAuth did not publish an active runtime.')
    assert(loaded~=previousRuntime or handoff.Claimed,'[neoperro] FlowAuth has not replaced the previous runtime.')
    local requested=handoff.Config
    loaded:ApplyConfig(requested)
    environment.neoperro=requested
    publish('__neoperroRuntimeV1',loaded)
    local privateKey=authKey
    local authorization={Runtime=loaded}
    authorization.MatchesKey=function(candidate)return privateKey~=nil and candidate==privateKey end
    publish('__neoperroLoaderAuthorizationV1',authorization)
    local destroy=loaded.Destroy
    if type(destroy)=='function'then
        loaded.Destroy=function(self,...)
            if self==loaded then
                privateKey=nil
                clearOwned('__neoperroLoaderAuthorizationV1',authorization)
                clearOwned('__neoperroRuntimeV1',loaded)
            end
            return destroy(self,...)
        end
    end
    registered=loaded
    releaseHandoff()
    clearKeyGlobals()
    connectPanel()
    return loaded
end
publish(handoffKey,handoff)
task.delay(60,function()
    if handoff.Pending and ownsHandoff()and os.clock()>=handoff.ExpiresAt then
        releaseHandoff()
        connectionKey,pendingConnection=nil,nil
    end
end)
script_key=connectionKey
environment.script_key=connectionKey
local started,result=pcall(function()
    local source=game:HttpGet('https://flowauth.net/v1/loaders/56265b6f33860b070090db29d343e59a.lua')
    local program,reason=loadstring(source,'@neoperro-flowauth')
    assert(type(program)=='function',reason or '[neoperro] FlowAuth did not return a Lua loader.')
    return program(connectionKey)
end)
clearKeyGlobals()
if not started then releaseHandoff();error(result,0)end
if registered then return registered end
local loaded=liveRuntime(result)and result or activeRuntime()
if liveRuntime(loaded)and(loaded~=previousRuntime or handoff.Claimed)then
    return handoff.Register(loaded)
end
warn('[neoperro] Waiting for FlowAuth to publish its runtime; repeat runs will queue settings without restarting authentication.')
return result

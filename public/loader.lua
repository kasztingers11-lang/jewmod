local environment = _G
if type(getgenv)=='function'then
    local ok,value=pcall(getgenv)
    if ok and type(value)=='table'then environment=value end
end
local stable=type(_G)=='table'and _G or environment
if type(environment.neoperro)~='table'and type(stable.neoperro)=='table'then
    environment.neoperro=stable.neoperro
end
local function activeRuntime()
    return environment.__neoperroRuntimeV1 or stable.__neoperroRuntimeV1
end
local connectionKey,forceReload = ...
if type(connectionKey) ~= 'string' then connectionKey = script_key or environment.script_key end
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
local runtime = activeRuntime()
local function matches(record)
    if type(record)~='table'or record.Runtime~=runtime or type(record.MatchesKey)~='function'then return false end
    local ok,accepted=pcall(record.MatchesKey,connectionKey)
    return ok and accepted==true
end
local authenticated=matches(stable.__neoperroLoaderAuthorizationV1)
    or matches(stable.__neoperroFlowAuthSessionV1)
if authenticated and not forceReload and type(runtime) == 'table' and runtime.Alive
    and runtime.Distribution == 'FlowAuth' and type(runtime.ApplyConfig) == 'function' then
    script_key = nil
    local result = runtime:ApplyConfig(environment.neoperro)
    if type(runtime.RefreshModDetect) == 'function' then runtime:RefreshModDetect(true) end
    connectPanel()
    return result
end

assert(type(environment.neoperro) == 'table', '[neoperro] Put your table above the loader.')
assert(type(connectionKey) == 'string' and #connectionKey > 0, '[neoperro] Pass your private key in the loader call.')
script_key=connectionKey
environment.script_key=connectionKey
local started,result=pcall(function()
    local source=game:HttpGet('https://flowauth.net/v1/loaders/56265b6f33860b070090db29d343e59a.lua')
    local program=loadstring(source,'@neoperro-flowauth')
    assert(type(program)=='function','[neoperro] FlowAuth did not return a Lua loader.')
    return program(connectionKey)
end)
script_key=nil
environment.script_key=nil
if not started then error(result,0)end
local loaded = activeRuntime()
if type(loaded)=='table'and loaded.Alive and loaded.Distribution=='FlowAuth'and type(loaded.ApplyConfig)=='function'then
    local privateKey=connectionKey
    local authorization={Runtime=loaded}
    authorization.MatchesKey=function(candidate)return privateKey~=nil and candidate==privateKey end
    stable.__neoperroLoaderAuthorizationV1=authorization
    local destroy=loaded.Destroy
    if type(destroy)=='function'then
        loaded.Destroy=function(self,...)
            if self==loaded then
                privateKey=nil
                if stable.__neoperroLoaderAuthorizationV1==authorization then stable.__neoperroLoaderAuthorizationV1=nil end
            end
            return destroy(self,...)
        end
    end
end
connectPanel()
return result



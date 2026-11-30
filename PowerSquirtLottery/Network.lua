local _, ns = ...
local prefix="PSLTEST"
local f=CreateFrame("Frame")
local ready=false
local pending,lastProbe,sequence,lastReply=nil,-100,0,-100
local status="Not checked"
local function say(s) print("|cff76c442PowerSquirt|r: "..s) end
local function canonical(name)
    if type(name)~="string" or name=="" then return nil end
    if not name:find("-",1,true) then name=name.."-"..GetRealmName() end
    return name:gsub("%s+",""):lower()
end
local function send(message,channel,target)
    if not ready then return false end
    local fn=C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
    if not fn then return false end
    local ok,result=pcall(fn,prefix,message,channel,target)
    return ok and result~=false
end
function ns.NetworkStatus()
    if pending and GetTime()-pending.started>10 then pending=nil; status="No response (timeout)" end
    return "Connectivity: "..status
end
function ns.ProbeHost()
    local host=PowerSquirtDB.configuredHost
    if not host then say("Set a test host with /pslhost set Character-Realm."); return end
    if GetTime()-lastProbe<5 then say("Allow five seconds between probes."); return end
    lastProbe=GetTime()
    sequence=sequence+1
    local token=tostring(time()).."-"..sequence
    pending={token=token,host=canonical(host),started=GetTime()}
    status="Awaiting reply"
    if not send("V1:PROBE:"..token,"WHISPER",host) then pending=nil; status="Send failed"; say(status) end
end
local function matchesReply(request,token,sender,now)
    return request and now-request.started<=10 and token==request.token and canonical(sender)==request.host
end
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent",function(self,event,...)
    if event=="PLAYER_LOGIN" then
        local register=C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
        if register then local ok,result=pcall(register,prefix); ready=ok and result~=false end
        if ready then self:RegisterEvent("CHAT_MSG_ADDON") end
        status=ready and "Ready for probe" or "Unavailable"
        return
    end
    local p,msg,channel,sender=...
    if p~=prefix or type(msg)~="string" or #msg>64 then return end
    local kind,token=msg:match("^V1:([A-Z]+):(%d+%-%d+)$")
    if not token then return end
    if kind=="PROBE" and channel=="WHISPER" and ns.IsConfiguredHost() and type(sender)=="string" then
        if GetTime()-lastReply<1 then return end
        lastReply=GetTime()
        send("V1:ACK:"..token,"WHISPER",sender)
    elseif kind=="ACK" and channel=="WHISPER" and pending and GetTime()-pending.started<=10 then
        if not matchesReply(pending,token,sender,GetTime()) then return end
        pending=nil
        status="Reply received from "..sender
        say(status)
    end
end)
SLASH_PSLNETWORK1="/pslnet"
SlashCmdList.PSLNETWORK=function(msg)
    if msg=="ping" then ns.ProbeHost()
    elseif msg=="loopback" then
        local request={token="123-1",host=canonical("DemoHost-TestRealm"),started=100}
        local ok=matchesReply(request,"123-1","DemoHost-TestRealm",101)
            and not matchesReply(request,"123-2","DemoHost-TestRealm",101)
            and not matchesReply(request,"123-1","OtherHost-TestRealm",101)
            and not matchesReply(request,"123-1","DemoHost-TestRealm",111)
        say(ok and "Local reply validation passed (4 checks; no network traffic)." or "Local reply validation failed.")
    elseif msg=="selftest" then
        local valid=("V1:PROBE:123-1"):match("^V1:([A-Z]+):(%d+%-%d+)$")
        local invalid=("V2:PROBE:bad"):match("^V1:([A-Z]+):(%d+%-%d+)$")
        say(valid=="PROBE" and not invalid and "Parser smoke test passed." or "Parser smoke test failed.")
    else say(ns.NetworkStatus()); say("Commands: ping, selftest, loopback, status") end
end

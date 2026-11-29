local prefix = "PSLOTTERY"
local frame = CreateFrame("Frame")
local enabled = false
local registered = false
local function say(s) print("|cff76c442PowerSquirt|r: "..s) end
local function record(event)
    local db = PowerSquirtDB
    if not enabled or not db then return end
    db.diagnostics = db.diagnostics or {}
    table.insert(db.diagnostics, {event=event, timestamp=time()})
    while #db.diagnostics > 100 do table.remove(db.diagnostics,1) end
    say(event)
end
local function send(payload, channel, target)
    if not registered then say("Addon messaging unavailable."); return end
    local fn = C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
    if not fn then return end
    local ok = pcall(fn,prefix,payload,channel,target)
    if not ok then say("Message send failed.") end
end
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent",function(self,event,...)
    if event == "PLAYER_LOGIN" then
        local fn = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
        if fn then
            local ok,result = pcall(fn,prefix)
            registered = ok and result ~= false
        end
        for _,name in ipairs({"CHAT_MSG_ADDON","TRADE_SHOW","TRADE_MONEY_CHANGED","TRADE_ACCEPT_UPDATE","TRADE_CLOSED","TRADE_REQUEST_CANCEL"}) do
            local ok = pcall(self.RegisterEvent,self,name)
            if not ok then say("Unsupported event: "..name) end
        end
    elseif event == "CHAT_MSG_ADDON" then
        local p,msg,channel,sender = ...
        if p ~= prefix then return end
        if msg == "PING:1" and channel == "GUILD" and PowerSquirtDB and PowerSquirtDB.localTestHost then
            send("PONG:1","WHISPER",sender)
        elseif msg == "PONG:1" and channel == "WHISPER" then
            say("Test host response from "..tostring(sender))
        end
    else
        record(event)
    end
end)
SLASH_PSLDIAGNOSTICS1 = "/psldiag"
SlashCmdList.PSLDIAGNOSTICS = function(msg)
    if msg == "on" then enabled=true; say("Event diagnostics enabled.")
    elseif msg == "off" then enabled=false; say("Event diagnostics disabled.")
    elseif msg == "clear" then PowerSquirtDB.diagnostics={}; say("Diagnostics cleared.")
    elseif msg == "host" then
        PowerSquirtDB.localTestHost = not PowerSquirtDB.localTestHost
        say("Local test host: "..tostring(PowerSquirtDB.localTestHost))
    elseif msg == "ping" then
        if IsInGuild() then send("PING:1","GUILD") else say("Join a guild first.") end
    else
        say("Commands: /psldiag on, off, clear, host, ping")
        say("Messaging registered: "..tostring(registered))
    end
end

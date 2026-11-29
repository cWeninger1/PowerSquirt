local _, ns = ...
local function say(s) print("|cff76c442PowerSquirt|r: "..s) end
local function normalize(s)
    return string.lower((s or ""):gsub("%s+",""))
end
function ns.CharacterIdentity()
    local name, realm = UnitFullName("player")
    if not name then return nil end
    realm = realm and realm ~= "" and realm or GetRealmName()
    return name.."-"..realm:gsub("%s+","")
end
function ns.IsConfiguredHost()
    local identity = ns.CharacterIdentity()
    local host = PowerSquirtDB and PowerSquirtDB.configuredHost
    return identity ~= nil and host ~= nil and normalize(identity) == normalize(host)
end
function ns.HostStatus()
    local host = PowerSquirtDB and PowerSquirtDB.configuredHost
    return "Configured test host: "..(host or "Not configured").."\nLocal role: "..(ns.IsConfiguredHost() and "Test host" or "Player")
end
SLASH_PSLHOST1 = "/pslhost"
SlashCmdList.PSLHOST = function(msg)
    if not PowerSquirtDB then return end
    local command, arg = msg:match("^%s*(%S*)%s*(.-)%s*$")
    if command == "self" then
        PowerSquirtDB.configuredHost = ns.CharacterIdentity()
    elseif command == "set" then
        if not arg:match("^[^%s%-]+%-.+$") then
            say("Use /pslhost set Character-Realm"); return
        end
        PowerSquirtDB.configuredHost = arg
    elseif command == "clear" then
        PowerSquirtDB.configuredHost = nil
    elseif command ~= "" and command ~= "status" then
        say("Commands: self, set Character-Realm, clear, status"); return
    end
    say(ns.HostStatus())
    say("Sandbox only. Local configuration is not secure authorization.")
end

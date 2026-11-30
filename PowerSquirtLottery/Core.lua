local addonName, ns = ...
local PSL = CreateFrame("Frame")
local db, window
local function log(message)
    print("|cff76c442PowerSquirt|r: " .. tostring(message))
end

local function initialize()
    PowerSquirtDB = type(PowerSquirtDB) == "table" and PowerSquirtDB or {}
    db = PowerSquirtDB
    db.schemaVersion = 1
    db.tickets = db.tickets or {}
    db.ledger = db.ledger or {}
    db.diagnostics = db.diagnostics or {}
    db.testCredits = db.testCredits or 100
    db.demoRewards = db.demoRewards or {}
    ns.InitDrawings()
    for _,ticket in ipairs(db.tickets) do
        if ns.IsScratch(ticket) and ticket.scratch then ns.RecordScratchReward(ticket) end
    end
end

local function styleButton(b)
    local normal=b:GetNormalTexture()
    if normal then normal:SetColorTexture(0.16,0.23,0.13,1) end
    local pushed=b:GetPushedTexture()
    if pushed then pushed:SetColorTexture(0.25,0.34,0.16,1) end
    local highlight=b:GetHighlightTexture()
    if highlight then highlight:SetColorTexture(0.70,0.82,0.35,0.18) end
    local line=b:CreateTexture(nil,"BORDER")
    line:SetPoint("BOTTOMLEFT",2,1)
    line:SetPoint("BOTTOMRIGHT",-2,1)
    line:SetHeight(1)
    line:SetColorTexture(0.60,0.49,0.24,1)
    local label=b:GetFontString()
    if label then label:SetTextColor(0.94,0.85,0.59) end
    b.pslLine=line
end

local function createWindow()
    local f = CreateFrame("Frame", "PowerSquirtLotteryFrame", UIParent, "BackdropTemplate")
    f:SetSize(660, 460)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    if f.SetBackdrop then
        f:SetBackdrop({bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=16, insets={left=4,right=4,top=4,bottom=4}})
        f:SetBackdropColor(0.055,0.085,0.065,0.98)
        f:SetBackdropBorderColor(0.65,0.52,0.2,1)
    else
        local bg = f:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.07,0.12,0.08,0.98)
    end
    local header=f:CreateTexture(nil,"ARTWORK")
    header:SetPoint("TOPLEFT",8,-8)
    header:SetPoint("TOPRIGHT",-8,-8)
    header:SetHeight(68)
    header:SetColorTexture(0.12,0.20,0.12,1)
    local rule=f:CreateTexture(nil,"ARTWORK")
    rule:SetPoint("TOPLEFT",18,-118)
    rule:SetPoint("TOPRIGHT",-18,-118)
    rule:SetHeight(1)
    rule:SetColorTexture(0.60,0.49,0.24,0.8)
    local title = f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    title:SetPoint("TOP",0,-19)
    local fontPath=title:GetFont()
    if fontPath then title:SetFont(fontPath,23,"OUTLINE") end
    title:SetText("|cff99dd55PowerSquirt Lottery|r")
    local subtitle = f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    subtitle:SetPoint("TOP",title,"BOTTOM",0,-6)
    subtitle:SetText("Murlock Squirt - Development Sandbox")
    local close = CreateFrame("Button",nil,f,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-3,-3)
    close:SetScript("OnClick",function() f:Hide() end)
    local content = f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    content:SetPoint("TOPLEFT",28,-132)
    content:SetWidth(604)
    content:SetJustifyV("TOP")
    content:SetJustifyH("LEFT")
    local scroll = CreateFrame("ScrollFrame", "PowerSquirtTicketScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT",28,-168)
    scroll:SetPoint("BOTTOMRIGHT",-34,18)
    local child = CreateFrame("Frame",nil,scroll)
    child:SetSize(590,1)
    scroll:SetScrollChild(child)
    local rows = {}
    local scratchWindow, openScratch
    local function refreshTickets(mode)
        mode = mode or 2
        local records = mode == 3 and db.demoDrawings or mode == 5 and db.ledger or db.tickets
        if mode == 7 then
            records={}
            local owner=ns.CharacterIdentity()
            for _,record in ipairs(db.demoRewards) do if record.owner==owner then records[#records+1]=record end end
        end
        scroll:SetVerticalScroll(0)
        for _, row in ipairs(rows) do row:Hide() end
        for i = 1,#records do
            local ticket = records[#records-i+1]
            local row = rows[i]
            if not row then
                row = CreateFrame("Button",nil,child)
                row:SetScript("OnClick",function(self) if ns.IsScratch(self.ticket) then openScratch(self.ticket) end end)
                row:SetSize(590,46)
                row:SetPoint("TOPLEFT",0,-(i-1)*50)
                local bg = row:CreateTexture(nil,"BACKGROUND")
                bg:SetAllPoints()
                bg:SetColorTexture(i%2==0 and 0.12 or 0.16,0.21,0.13,0.85)
                row.label = row:CreateFontString(nil,"OVERLAY","GameFontNormal")
                row.label:SetPoint("TOPLEFT",50,-7)
                row.detail = row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
                row.detail:SetPoint("TOPLEFT",50,-25)
                row.label:SetTextColor(0.93,0.82,0.53)
                row.detail:SetTextColor(0.75,0.82,0.73)
                row.icon=row:CreateTexture(nil,"ARTWORK")
                row.icon:SetSize(30,30)
                row.icon:SetPoint("LEFT",9,0)
                row.accent=row:CreateTexture(nil,"ARTWORK")
                row.accent:SetPoint("TOPLEFT",0,0)
                row.accent:SetPoint("BOTTOMLEFT",0,0)
                row.accent:SetWidth(2)
                row.accent:SetColorTexture(0.63,0.53,0.27,1)
                rows[i] = row
            end
            row.ticket = mode == 2 and ticket or nil
            row.icon:SetTexture(mode == 3 and 134400 or mode == 5 and 133784 or ns.IsScratch(ticket) and 134327 or 134400)
            if mode == 7 then
                row.label:SetText(ticket.product.."  |  +"..ticket.points.." pts")
                row.detail:SetText(ticket.ticketID.."  |  "..ticket.result.."  |  "..date("%Y-%m-%d %H:%M",ticket.timestamp))
            elseif mode == 3 then
                row.label:SetText("Drawing #"..ticket.id.."  |  "..ns.FormatNumbers(ticket.numbers))
                row.detail:SetText(ticket.entries.." demo entries  |  "..date("%Y-%m-%d %H:%M",ticket.created))
            elseif mode == 5 then
                row.label:SetText(ticket.id.."  |  "..(ticket.type or "DEMO"))
                row.detail:SetText(tostring(ticket.credits or 0).." fictional credits  |  "..date("%Y-%m-%d %H:%M",ticket.timestamp))
            else
                row.label:SetText(ticket.product..(ticket.numbers and "  |  "..ns.FormatNumbers(ticket.numbers) or ""))
                row.detail:SetText(ticket.id.."  |  "..ticket.status..(ns.IsScratch(ticket) and "  |  Click to reveal" or ""))
            end
            row:Show()
        end
        child:SetHeight(math.max(1,scroll:GetHeight(),#records*50))
        scroll:UpdateScrollChildRect()
        scroll:SetVerticalScroll(0)
    end
    scratchWindow, openScratch = ns.CreateScratchWindow(f,refreshTickets)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function(self,delta)
        self:SetVerticalScroll(math.max(0,math.min(self:GetVerticalScrollRange(),self:GetVerticalScroll()-delta*50)))
    end)
    scroll:Hide()
    local controls = {}
    local navigation = {}
    local adminMode = false
    local currentPage = 1
    local manual = CreateFrame("EditBox",nil,f,"InputBoxTemplate")
    manual:SetSize(350,30)
    manual:SetPoint("TOPLEFT",32,-350)
    manual:SetAutoFocus(false)
    manual:SetMaxLetters(30)
    manual:SetText("")
    manual:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    manual:Hide()
    local hint = f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT",28,-325)
    hint:SetText("Manual: five unique 1-69 numbers, then one 1-26 number")
    hint:Hide()
    local footer=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    footer:SetPoint("BOTTOM",0,10)
    footer:SetTextColor(0.60,0.68,0.58)
    footer:SetText("POWER SQUIRT  /  LOCAL DEMO  /  v0.9.3")
    local pages = {
        {"Shop",function() return "Demo collection shop | Fictional credits: "..db.testCredits.."\nNo real gold, prizes or cash value." end},
        {"My Tickets",function() return "Demo ticket collection: "..#db.tickets..(#db.tickets == 0 and "  |  Visit the Shop to add tickets." or "") end},
        {"Results",function() return "Demo drawings: "..#db.demoDrawings.."  |  Next: #"..db.demoDrawingID..(#db.demoDrawings==0 and "  |  No results yet." or "") end},
        {"Host",function() return ns.HostStatus().."\n"..ns.NetworkStatus().."\n\nLedger records: "..#db.ledger.."\nTrade diagnostics: "..#db.diagnostics.."\n\nNo live payments or payouts enabled." end},
        {"Ledger",function() return "Local demo ledger: "..#db.ledger.." records" end},
        {"Settings",function() return ns.HostStatus().."\n"..ns.NetworkStatus().."\n\nConfigure a test host with /pslhost set Character-Realm.\nLocal demo only. No redeemable value." end},
        {"Rewards",function() return "Reward wallet: "..ns.DemoRewardBalance(ns.CharacterIdentity()).." points | Nonredeemable achievements" end}
    }
    local function showPage(index)
        if (index == 4 or index == 5) and (not adminMode or not ns.IsConfiguredHost()) then adminMode=false; index=6 end
        currentPage = index
        title:SetText(adminMode and "|cff99dd55PowerSquirt Admin|r" or "|cff99dd55PowerSquirt Lottery|r")
        for _, item in ipairs(navigation) do
            item.button:SetShown(item.admin == adminMode)
            local selected=item.index == index
            item.button.pslLine:SetColorTexture(selected and 0.65 or 0.60,selected and 0.90 or 0.49,selected and 0.32 or 0.24,1)
            local texture=item.button:GetNormalTexture()
            if texture then texture:SetColorTexture(selected and 0.25 or 0.16,selected and 0.35 or 0.23,0.13,1) end
        end
        scratchWindow:Hide()
        manual:SetShown(index == 1)
        hint:SetShown(index == 1)
        if index ~= 1 then manual:ClearFocus() end
        local hasList = index == 2 or index == 3 or index == 5 or index == 7
        scroll:SetShown(hasList)
        scroll:SetPoint("BOTTOMRIGHT",-34,index == 5 and 64 or 32)
        if hasList then refreshTickets(index) end
        content:SetText(pages[index][2]())
        for _, control in ipairs(controls) do control.button:SetShown(control.page == index) end
    end
    local function action(label,x,y,width,page,callback)
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetSize(width,page == 1 and 40 or 30)
        b:SetPoint("TOPLEFT",x,y)
        b:SetText(label)
        styleButton(b)
        b:SetScript("OnClick",function() callback(); showPage(currentPage) end)
        table.insert(controls,{button=b,page=page})
    end
    for i,p in ipairs(ns.Products) do
        local id=p.id
        action((id=="power" and "PowerSquirt Quick Pick" or p.name).." ("..p.cost..")",28+((i-1)%2)*308,-194-math.floor((i-1)/2)*52,296,1,function()
            local ok,message=ns.BuyDemoTicket(id)
            log(message)
        end)
    end

    action("Manual Pick (5)",400,-345,232,1,function()
        local numbers,err=ns.ParseNumbers(manual:GetText())
        if not numbers then log(err); return end
        local ok,message=ns.BuyDemoTicket("power",numbers,"Manual Pick")
        log(message)
        if ok then manual:SetText(""); manual:ClearFocus() end
    end)
    action("Run Demo Drawing",28,-355,290,4,function()
        local ok,message=ns.RunDemoDrawing()
        log(message)
    end)
    action("Refill Test Credits",342,-355,290,4,function()
        db.testCredits=100
        log("Fictional credits restored to 100.")
    end)
    action("View Demo Ledger",28,-305,290,4,function() showPage(5) end)
    action("Check Connection",342,-305,290,4,function() ns.ProbeHost() end)
    action("Back to Host",28,-402,220,5,function() showPage(4) end)
    action("Check Connection",22,-245,220,6,function() ns.ProbeHost() end)
    action("Refill Test Credits",260,-245,240,6,function() db.testCredits=100; log("Fictional credits restored to 100.") end)
    local function nav(label,index,slot,isAdmin)
        local i=slot
        local b = CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetSize(isAdmin and 147 or 116,30)
        b:SetPoint("TOPLEFT",28+(i-1)*(isAdmin and 152 or 122),-82)
        b:SetText(label)
        styleButton(b)
        b:SetScript("OnClick",function() showPage(index) end)
        table.insert(navigation,{button=b,admin=isAdmin,index=index})
    end
    nav("Shop",1,1,false)
    nav("My Tickets",2,2,false)
    nav("Results",3,3,false)
    nav("Rewards",7,4,false)
    nav("Settings",6,5,false)
    nav("Dashboard",4,1,true)
    nav("Demo Ledger",5,2,true)
    function f:OpenMode(wantsAdmin)
        if wantsAdmin and not ns.IsConfiguredHost() then log("Configure your local test host first."); return end
        if self:IsShown() and adminMode == wantsAdmin then self:Hide(); return end
        adminMode=wantsAdmin
        self:Show()
        showPage(adminMode and 4 or 1)
    end
    f:Hide()
    return f
end

PSL:RegisterEvent("ADDON_LOADED")
PSL:SetScript("OnEvent",function(self,event,name)
    if event == "ADDON_LOADED" and name == addonName then
        initialize()
        SLASH_POWERSQUIRTLOTTERY1 = "/psl"
        SLASH_POWERSQUIRTLOTTERY2 = "/powersquirt"
        SlashCmdList.POWERSQUIRTLOTTERY = function()
            if not window then window = createWindow() end
            window:OpenMode(false)
        end
        SLASH_PSLADMIN1 = "/psladmin"
        SlashCmdList.PSLADMIN = function()
            if not window then window = createWindow() end
            window:OpenMode(true)
        end
        self:UnregisterEvent("ADDON_LOADED")
        log("Loaded. Type /psl to open.")
    end
end)

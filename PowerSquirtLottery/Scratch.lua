local _, ns = ...
local icons = {
    Shell="INV_Misc_Shell_01", Pearl="INV_Misc_Gem_Pearl_02", Fish="INV_Misc_Fish_02",
    Map="INV_Misc_Map_01", Chest="INV_Misc_TreasureChest_01", Key="INV_Misc_Key_03",
    Crown="INV_Crown_01", Star="INV_Misc_Gem_Diamond_01"
}
local patterns = {
    ["Murloc Millions"]={"Shell","Pearl","Shell","Fish","Pearl","Fish","Shell","Fish","Pearl"},
    ["Squirt's Treasure"]={"Map","Chest","Key","Key","Map","Chest","Chest","Key","Map"},
    ["Golden Murloc"]={"Crown","Shell","Star","Star","Crown","Shell","Shell","Star","Crown"}
}
local legends = {
    ["Murloc Millions"]={"Shell","Pearl","Fish"},
    ["Squirt's Treasure"]={"Map","Chest","Key"},
    ["Golden Murloc"]={"Crown","Shell","Star"}
}
local lines={{1,2,3},{4,5,6},{7,8,9},{1,4,7},{2,5,8},{3,6,9},{1,5,9},{3,5,7}}
local tiers={"Bronze","Silver","Gold"}
local demoPoints={10,25,100}
local tierColors={"|cffcf9869","|cffc0c0c0","|cffffd700"}
local function evaluateArtwork(ticket)
    local matched,marked={},{}
    local cells=ticket.scratch.cells
    if ticket.product=="Squirt's Treasure" then
        local counts={}
        for i=1,9 do local s=cells[i]; counts[s]=(counts[s] or 0)+1 end
        for i=1,9 do if counts[cells[i]]>=3 then matched[cells[i]]=true; marked[i]=true end end
    else
        for _,line in ipairs(lines) do
            local a,b,c=line[1],line[2],line[3]
            if cells[a] and cells[a]==cells[b] and cells[a]==cells[c] then
                matched[cells[a]]=true
                marked[a]=true; marked[b]=true; marked[c]=true
            end
        end
    end
    local best=0
    for i,s in ipairs(legends[ticket.product]) do if matched[s] then best=i end end
    return best>0 and tiers[best].." achievement" or "No matching combination",marked,best
end
-- Local, nontransferable achievement points. The ledger is the balance source.
function ns.RecordScratchReward(ticket)
    if not ticket.scratch or not ticket.id or not ticket.owner then return end
    for i=1,9 do if not ticket.scratch.revealed[i] then return end end
    local outcome,_,tier=evaluateArtwork(ticket)
    ticket.status=outcome
    local db=PowerSquirtDB
    db.demoRewards=db.demoRewards or {}
    for _,record in ipairs(db.demoRewards) do
        if record.ticketID==ticket.id then return record end
    end
    if tier==0 then return end
    local record={id="RWD-"..ticket.id,ticketID=ticket.id,owner=ticket.owner,
        product=ticket.product,result=outcome,points=demoPoints[tier],timestamp=time()}
    table.insert(db.demoRewards,record)
    return record
end
function ns.DemoRewardBalance(owner)
    local total=0
    for _,record in ipairs(PowerSquirtDB.demoRewards or {}) do
        if record.owner==owner then total=total+record.points end
    end
    return total
end
function ns.IsScratch(ticket)
    return ticket and patterns[ticket.product] ~= nil
end
function ns.PrepareScratch(ticket)
    if not ns.IsScratch(ticket) then return false end
    if not ticket.scratch then
        ticket.scratch={cells={},revealed={}}
        for i,v in ipairs(patterns[ticket.product]) do ticket.scratch.cells[i]=v end
        ticket.status="Unrevealed demo"
    end
    local count=0
    for i=1,9 do if ticket.scratch.revealed[i] then count=count+1 end end
    if count==9 then ns.RecordScratchReward(ticket) end
    return true
end
function ns.RevealScratch(ticket,index)
    if not ns.PrepareScratch(ticket) or index<1 or index>9 then return end
    ticket.scratch.revealed[index]=true
    local count=0
    for i=1,9 do if ticket.scratch.revealed[i] then count=count+1 end end
    if count==9 then ns.RecordScratchReward(ticket) else ticket.status="Revealed "..count.."/9" end
end
function ns.CreateScratchWindow(parent,onChanged)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    f:SetSize(590,320)
    f:SetPoint("TOP",parent,"TOP",0,-120)
    f:SetFrameLevel(parent:GetFrameLevel()+20)
    f:EnableMouse(true)
    if f.SetBackdrop then
        f:SetBackdrop({bgFile="Interface\\ChatFrame\\ChatFrameBackground",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=16})
        f:SetBackdropColor(0.06,0.10,0.07,1)
    else
        local bg=f:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.06,0.10,0.07,1)
    end
    local title=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    title:SetPoint("TOP",0,-12)
    local note=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    note:SetPoint("TOP",0,-35)
    note:SetText("")
    local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",0,0)
    close:SetScript("OnClick",function() f:Hide(); onChanged() end)
    local active,buttons
    buttons={}
    local result=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    result:SetPoint("TOPLEFT",24,-238)
    local progress=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    progress:SetPoint("TOPLEFT",24,-260)
    local revealAll=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    revealAll:SetSize(180,26)
    revealAll:SetPoint("BOTTOMLEFT",24,12)
    revealAll:SetText("Reveal All")
    local legendTitle=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    legendTitle:SetPoint("TOPLEFT",410,-62)
    legendTitle:SetText("MATCH LEGEND")
    local rule=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    rule:SetPoint("TOPLEFT",24,-238)
    rule:SetWidth(370)
    rule:SetJustifyH("LEFT")
    result:ClearAllPoints()
    result:SetPoint("TOPLEFT",24,-261)
    progress:ClearAllPoints()
    progress:SetPoint("TOPLEFT",410,-238)
    local legendRows={}
    for i=1,3 do
        local row=CreateFrame("Frame",nil,f)
        row:SetSize(156,43)
        row:SetPoint("TOPLEFT",410,-82-(i-1)*47)
        local bg=row:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.13,0.20,0.12,1)
        row.icon=row:CreateTexture(nil,"ARTWORK")
        row.icon:SetSize(24,24)
        row.icon:SetPoint("LEFT",6,0)
        row.label=row:CreateFontString(nil,"OVERLAY","GameFontNormal")
        row.label:SetPoint("TOPLEFT",37,-5)
        row.count=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        row.count:SetPoint("TOPLEFT",37,-21)
        legendRows[i]=row
    end
    local footer=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    footer:SetPoint("BOTTOMRIGHT",-16,20)
    footer:SetTextColor(0.65,0.72,0.62)
    footer:SetText("Demo - no redeemable value")
    local function countRevealed()
        local n=0
        for i=1,9 do if active.scratch.revealed[i] then n=n+1 end end
        return n
    end
    local function refresh()
        local count=countRevealed()
        local outcome,marked,tier=evaluateArtwork(active)
        for i,b in ipairs(buttons) do
            local visible=active.scratch.revealed[i]
            local symbol=active.scratch.cells[i]
            b:SetText(visible and ("      "..symbol) or "?")
            b.icon:SetTexture(visible and ("Interface\\Icons\\"..(icons[symbol] or "INV_Misc_QuestionMark")) or "Interface\\Icons\\INV_Misc_QuestionMark")
            b.icon:SetShown(visible and true or false)
            b:SetEnabled(not visible)
            b.accent:SetShown(count==9 and marked[i] and true or false)
        end
        for i,symbol in ipairs(legends[active.product]) do
            local row=legendRows[i]
            row.icon:SetTexture("Interface\\Icons\\"..icons[symbol])
            row.label:SetText("3 x "..symbol)
            row.count:SetText(tierColors[i]..tiers[i].." | "..demoPoints[i].." pts|r")
        end
        rule:SetText(active.product=="Squirt's Treasure" and "Match 3 identical symbols anywhere." or "Match 3 in a row, column or diagonal.")
        progress:SetText(count.."/9 revealed")
        result:SetText(count==9 and ("|cffe9c478"..outcome..(tier>0 and "  +"..demoPoints[tier].." pts" or "").."|r") or "In progress")
        revealAll:SetEnabled(count<9)
    end
    revealAll:SetScript("OnClick",function()
        for i=1,9 do ns.RevealScratch(active,i) end
        refresh()
    end)
    for i=1,9 do
        local index=i
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetSize(120,48)
        b:SetPoint("TOPLEFT",24+((i-1)%3)*124,-62-math.floor((i-1)/3)*54)
        b.icon=b:CreateTexture(nil,"OVERLAY")
        b.icon:SetSize(25,25)
        b.icon:SetPoint("LEFT",10,0)
        b.accent=b:CreateTexture(nil,"OVERLAY")
        b.accent:SetPoint("BOTTOMLEFT",5,3)
        b.accent:SetPoint("BOTTOMRIGHT",-5,3)
        b.accent:SetHeight(2)
        b.accent:SetColorTexture(0.85,0.68,0.28,1)
        b.accent:Hide()
        b:SetScript("OnClick",function() ns.RevealScratch(active,index); refresh() end)
        buttons[i]=b
    end
    f:Hide()
    return f,function(ticket)
        if not ns.PrepareScratch(ticket) then return end
        active=ticket
        title:SetText(ticket.product)
        note:SetText(ticket.id)
        refresh()
        f:Show()
    end
end

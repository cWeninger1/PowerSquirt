local _, ns = ...
local patterns = {
    ["Murloc Millions"]={"Shell","Pearl","Shell","Fish","Pearl","Fish","Shell","Fish","Pearl"},
    ["Squirt's Treasure"]={"Map","Chest","Key","Key","Map","Chest","Chest","Key","Map"},
    ["Golden Murloc"]={"Crown","Shell","Star","Star","Crown","Shell","Shell","Star","Crown"}
}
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
    return true
end
function ns.RevealScratch(ticket,index)
    if not ns.PrepareScratch(ticket) or index<1 or index>9 then return end
    ticket.scratch.revealed[index]=true
    local count=0
    for i=1,9 do if ticket.scratch.revealed[i] then count=count+1 end end
    ticket.status=count==9 and "Artwork revealed" or ("Revealed "..count.."/9")
end
function ns.CreateScratchWindow(parent,onChanged)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    f:SetSize(470,220)
    f:SetPoint("TOP",parent,"TOP",0,-125)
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
    note:SetText("Reveal the artwork. No prizes or redeemable value.")
    local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",0,0)
    close:SetScript("OnClick",function() f:Hide(); onChanged() end)
    local active,buttons
    buttons={}
    local function refresh()
        for i,b in ipairs(buttons) do
            local visible=active.scratch.revealed[i]
            b:SetText(visible and active.scratch.cells[i] or "?")
            b:SetEnabled(not visible)
        end
    end
    for i=1,9 do
        local index=i
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetSize(128,40)
        b:SetPoint("TOPLEFT",38+((i-1)%3)*132,-55-math.floor((i-1)/3)*45)
        b:SetScript("OnClick",function() ns.RevealScratch(active,index); refresh() end)
        buttons[i]=b
    end
    f:Hide()
    return f,function(ticket)
        if not ns.PrepareScratch(ticket) then return end
        active=ticket
        title:SetText(ticket.product.." | "..ticket.id)
        refresh()
        f:Show()
    end
end

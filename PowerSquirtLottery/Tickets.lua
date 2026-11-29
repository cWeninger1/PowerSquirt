local _, ns = ...
ns.Products = {
    {id="power", name="PowerSquirt", cost=5},
    {id="murloc", name="Murloc Millions", cost=3},
    {id="treasure", name="Squirt's Treasure", cost=5},
    {id="golden", name="Golden Murloc", cost=10}
}
function ns.BuyDemoTicket(productID, numbers, entryType)
    local db = PowerSquirtDB
    local product
    for _, p in ipairs(ns.Products) do
        if p.id == productID then product=p; break end
    end
    if not product then return false,"Unknown demo product." end
    if db.testCredits < product.cost then return false,"Not enough fictional credits." end
    if productID == "power" and not numbers then
        numbers=ns.QuickNumbers()
        entryType="Quick Pick"
    end
    db.nextDemoID = (db.nextDemoID or 0) + 1
    local ticket = {id=string.format("DEMO-%06d",db.nextDemoID), product=product.name,
        owner=ns.CharacterIdentity(), created=time(), status="Preview only"}
    if productID == "power" then
        ticket.numbers=numbers
        ticket.entryType=entryType or "Manual Pick"
        ticket.demoDrawing=db.demoDrawingID
        ticket.status="Pending demo"
    end
    db.testCredits = db.testCredits - product.cost
    table.insert(db.tickets,ticket)
    table.insert(db.ledger,{id=ticket.id, type="DEMO", credits=product.cost, timestamp=ticket.created})
    return true,"Added "..ticket.id.." to your demo collection."
end
function ns.TicketPage(offset)
    local tickets = PowerSquirtDB.tickets
    local lines = {"Demo ticket collection: "..#tickets,""}
    for i=math.min(#tickets, #tickets-offset),math.max(1,#tickets-offset-4),-1 do
        local t=tickets[i]
        if t then lines[#lines+1]=t.id.."  |  "..t.product.."  |  "..t.status end
    end
    if #tickets == 0 then lines[#lines+1]="No demo tickets yet. Visit the Shop." end
    return table.concat(lines,"\n")
end

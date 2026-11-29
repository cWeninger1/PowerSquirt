local _, ns = ...
function ns.InitDrawings()
    local db=PowerSquirtDB
    db.demoDrawings=db.demoDrawings or {}
    db.demoDrawingID=db.demoDrawingID or 1
end
function ns.ParseNumbers(s)
    local a,b,c,d,e,p=s:match("^%s*(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s*$")
    if not p then return nil,"Enter six space-separated numbers." end
    local numbers={tonumber(a),tonumber(b),tonumber(c),tonumber(d),tonumber(e)}
    local seen={}
    for _,n in ipairs(numbers) do
        if n<1 or n>69 or seen[n] then return nil,"Main numbers must be distinct and between 1 and 69." end
        seen[n]=true
    end
    p=tonumber(p)
    if p<1 or p>26 then return nil,"Last number must be between 1 and 26." end
    table.sort(numbers)
    return {main=numbers,power=p}
end
function ns.QuickNumbers()
    local numbers,seen={},{}
    while #numbers<5 do
        local n=math.random(1,69)
        if not seen[n] then seen[n]=true; numbers[#numbers+1]=n end
    end
    table.sort(numbers)
    return {main=numbers,power=math.random(1,26)}
end
function ns.FormatNumbers(numbers)
    if not numbers then return "" end
    return table.concat(numbers.main,"  ").."  |  "..numbers.power
end
function ns.RunDemoDrawing()
    if not ns.IsConfiguredHost() then return false,"Configure the local test host first." end
    local db=PowerSquirtDB
    local id=db.demoDrawingID
    local entries=0
    for _,t in ipairs(db.tickets) do
        if t.demoDrawing==id and t.status=="Pending demo" then entries=entries+1 end
    end
    if entries==0 then return false,"No numbered demo tickets in this drawing." end
    local result=ns.QuickNumbers()
    local seen={}
    for _,n in ipairs(result.main) do seen[n]=true end
    for _,t in ipairs(db.tickets) do
        if t.demoDrawing==id and t.status=="Pending demo" then
            local count=0
            for _,n in ipairs(t.numbers.main) do if seen[n] then count=count+1 end end
            t.matches=count
            t.powerMatch=t.numbers.power==result.power
            t.status=count.." main match(es)"..(t.powerMatch and " + bonus" or "")
        end
    end
    table.insert(db.demoDrawings,{id=id,numbers=result,created=time(),entries=entries})
    db.demoDrawingID=id+1
    return true,"Demo drawing "..id.." completed. No prizes awarded."
end
function ns.DrawingResults()
    local db=PowerSquirtDB
    local lines={"Local demo results | Next drawing: "..db.demoDrawingID,""}
    for i=#db.demoDrawings,math.max(1,#db.demoDrawings-3),-1 do
        local d=db.demoDrawings[i]
        lines[#lines+1]="Drawing #"..d.id.." ("..d.entries.." entries)"
        lines[#lines+1]=ns.FormatNumbers(d.numbers)
    end
    if #db.demoDrawings==0 then lines[#lines+1]="No demo drawings yet." end
    return table.concat(lines,"\n")
end

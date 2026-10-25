print("PlaceVersion", game.PlaceVersion)
local be = Instance.new("BindableEvent")
local order = {}
for i = 1, 4 do be.Event:Connect(function() table.insert(order, i) end) end
be:Fire()
task.wait(0.2)
print("bindable order", table.concat(order, ","))
-- engine signal: attribute changed
local f = Instance.new("Folder")
local o2 = {}
for i = 1, 4 do f.AttributeChanged:Connect(function() table.insert(o2, i) end) end
f:SetAttribute("x", 1)
task.wait(0.2)
print("engine order", table.concat(o2, ","))
return table.concat(order, ",") .. " | " .. table.concat(o2, ",")

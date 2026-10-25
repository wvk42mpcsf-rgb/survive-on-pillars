
local HttpService = game:GetService("HttpService")
task.wait(8)
local out = {}
for _, e in game:GetService("LogService"):GetLogHistory() do
  if e.messageType ~= Enum.MessageType.MessageOutput or string.find(e.message, "ItemHandler") then
    table.insert(out, tostring(e.messageType.Name) .. ": " .. string.sub(e.message, 1, 260))
  end
  if #out > 30 then break end
end
return HttpService:JSONEncode(out)

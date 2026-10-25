local BotAI = require(game:GetService("ServerScriptService").BotAI)
for _, p in ipairs(BotAI.getPillars()) do
  local hits = 0
  for i = 1, 20 do local x = p.cx + (math.random()*2-1)*(p.hx-5); local z = p.cz + (math.random()*2-1)*(p.hz-5)
    if BotAI._groundBelow(Vector3.new(x, p.top + 3, z)) then hits += 1 end end
  local r = workspace:Raycast(Vector3.new(p.cx, p.top + 20, p.cz), Vector3.new(0, -60, 0))
  print(p.model.Name, "top", math.floor(p.top), "hits/20", hits, "firsthit", r and r.Instance:GetFullName() or "none", r and math.floor(r.Position.Y) or "")
end

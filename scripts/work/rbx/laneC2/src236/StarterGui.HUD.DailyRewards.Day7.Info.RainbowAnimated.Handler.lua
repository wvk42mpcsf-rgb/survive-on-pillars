-- https://lua.expert/
-- v230 (Tab bug sweep): deprecated wait() -> task.wait(), and `z` is now local (it leaked into the global table).
local v1 = script.Parent
while task.wait() do
	local v2 = os.clock() % 2.5 / 2.5
	local t = {}
	for i = 1, 7 do
		local z = Color3.fromHSV(v2 - (i - 1) / 6, 1, 1)
		if v2 - (i - 1) / 6 < 0 then
			z = Color3.fromHSV(v2 - (i - 1) / 6 + 1, 1, 1)
		end
		table.insert(t, (ColorSequenceKeypoint.new((i - 1) / 6, z)))
	end
	v1.Color = ColorSequence.new(t)
end

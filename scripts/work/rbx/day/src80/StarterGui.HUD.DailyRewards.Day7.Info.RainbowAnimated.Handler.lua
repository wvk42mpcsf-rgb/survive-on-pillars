-- https://lua.expert/
local v1 = script.Parent
while wait() do
	local v2 = tick() % 2.5 / 2.5
	local t = {}
	for i = 1, 7 do
		z = Color3.fromHSV(v2 - (i - 1) / 6, 1, 1)
		if v2 - (i - 1) / 6 < 0 then
			z = Color3.fromHSV(v2 - (i - 1) / 6 + 1, 1, 1)
		end
		table.insert(t, (ColorSequenceKeypoint.new((i - 1) / 6, z)))
	end
	v1.Color = ColorSequence.new(t)
end
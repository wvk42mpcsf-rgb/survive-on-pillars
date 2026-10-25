-- apply.luau <specfile>: generic patcher for the v43+ bugfix versions (Tab, Oct 10 2026).
-- spec lines: REPLACE <FullName> <newSrcFile> <expectedOldSrcFile> | NEW <ParentFullName> <Name> <Class> <srcFile> | DISABLE <FullName> | DELETE <FullName>
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local function find(full)
	local cur = game
	for part in string.gmatch(full, "[^%.]+") do
		local nxt = cur:FindFirstChild(part)
		if not nxt and cur == game then nxt = game:GetService(part) end
		assert(nxt, "missing " .. full .. " at " .. part)
		cur = nxt
	end
	return cur
end
local n = 0
for line in string.gmatch(fs.readFile(process.args[1]), "[^\n]+") do
	local w = {}
	for x in string.gmatch(line, "%S+") do table.insert(w, x) end
	if w[1] == "REPLACE" then
		local inst = find(w[2])
		assert(inst.Source == fs.readFile(w[4]), "unexpected current source for " .. w[2])
		inst.Source = fs.readFile(w[3]); n += 1
	elseif w[1] == "NEW" then
		local parent = find(w[2])
		assert(not parent:FindFirstChild(w[3]), "already exists " .. w[3])
		local inst = roblox.Instance.new(w[4]); inst.Name = w[3]; inst.Source = fs.readFile(w[5]); inst.Parent = parent; n += 1
	elseif w[1] == "DISABLE" then
		find(w[2]).Disabled = true; n += 1
	elseif w[1] == "DELETE" then
		find(w[2]):Destroy(); n += 1
	end
end
fs.writeFile(FILE, roblox.serializePlace(game))
print("applied", n)

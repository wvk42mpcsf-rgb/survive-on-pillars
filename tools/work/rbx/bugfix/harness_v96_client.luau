
-- harness_v96_client.luau (Tab, v96): runs the REAL ItemClient + AimController + ProjectileFX + ItemAnims in a mock CLIENT
-- (LocalPlayer, camera, input, RenderStepped) and drives every item kind through equip -> input -> server messages -> FX.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local luau = require("@lune/luau")
local M = require("./srvmock")
local V3 = roblox.Vector3; local CF = roblox.CFrame; local V2 = roblox.Vector2
local SRC = "/home/user/tab/work/items/src/"
local function s(n) return fs.readFile(SRC .. n .. ".lua") end
local Inst = getmetatable(M.new("Folder"))
local sent = {}
Inst.FireServer = function(self, ...) table.insert(sent, { remote = self.Name, n = select("#", ...), ... }) end
Inst.Emit = function() end
Inst.Play = function(self) rawset(self, "__played", true) end
Inst.Stop = function() end
Inst.ViewportPointToRay = function(self, x, y)
	-- Lune's CFrame.LookVector is mirrored vs Roblox, so the mock ray uses the camera's real aim point
	local o = self.CFrame.Position
	return { Origin = o, Direction = (V3.new(0, 10, -40) - o).Unit }
end
Inst.GetMouseLocation = function() return V2.new(400, 300) end
Inst.BindAction = function(self, name) rawset(self, "__bound", name) end
Inst.UnbindAction = function(self) rawset(self, "__bound", nil) end
Inst.SetTitle = function() end
Inst.SetPosition = function() end
Inst.BindToRenderStep = function(self, name, pri, fn) rawset(self, "__rs_" .. name, fn) end

local game = M.world()
local RS, ws = game.ReplicatedStorage, game.Workspace
local IS = M.new("Folder"); IS.Name = "ItemSystem"; IS.Parent = RS
local mods = {}
for _, n in ipairs({ "ItemDefs", "Ballistics", "AimController", "ProjectileFX", "ItemAnims" }) do
	local m = M.new("ModuleScript"); m.Name = n; m.Parent = IS; mods[m] = s("ReplicatedStorage.ItemSystem." .. n)
end
local assets = M.new("Folder"); assets.Name = "Assets"; assets.Parent = IS
local arrow = M.new("Model"); arrow.Name = "Arrow"; arrow.Parent = assets
local sh = M.new("Part"); sh.Name = "Arrow_Shaft"; sh.Parent = arrow; arrow.PrimaryPart = sh
local rem = M.new("Folder"); rem.Name = "ItemRemotes"; rem.Parent = RS
local AE = M.new("RemoteEvent"); AE.Name = "ItemAction"; AE.Parent = rem
local FX = M.new("RemoteEvent"); FX.Name = "ItemFX"; FX.Parent = rem
rawget(FX, "__p").OnClientEvent = M.Signal()
-- client services
game.RunService.RenderStepped = M.Signal()
local UIS = M.new("UserInputService"); UIS.Name = "UserInputService"; UIS.Parent = game
UIS.MouseEnabled = true; UIS.TouchEnabled = false; UIS.MouseBehavior = roblox.Enum.MouseBehavior.Default
local CAS = M.new("ContextActionService"); CAS.Name = "ContextActionService"; CAS.Parent = game
local cam = M.new("Camera"); cam.Name = "Camera"; cam.Parent = ws
cam.CFrame = CF.new(V3.new(3, 14, 12), V3.new(0, 10, -40)); cam.ViewportSize = V2.new(800, 600); cam.FieldOfView = 70
ws.CurrentCamera = cam
function ws:Raycast(o, d, p)
	local y0, y1 = o.Y, o.Y + d.Y
	if y0 > 0 and y1 <= 0 then local t = y0 / (y0 - y1) return { Position = o + d * t, Instance = ws.Terrain, Normal = V3.new(0, 1, 0) } end
	return nil
end
-- the local player
local P, char = M.player(game, "Me", 7, V3.new(0, 10, 0))
P:SetAttribute("InRound", true)
local pg = M.new("PlayerGui"); pg.Name = "PlayerGui"; pg.Parent = P
game.Players.LocalPlayer = P
local hum = char.Humanoid
hum.CameraOffset = V3.new(); hum.AutoRotate = true; hum.RigType = roblox.Enum.HumanoidRigType.R15
local animator = M.new("Animator"); animator.Name = "Animator"; animator.Parent = hum
local head = M.new("Part"); head.Name = "Head"; head.CFrame = CF.new(0, 11.5, 0); head.Parent = char
-- a bot to swap with, straight ahead
local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = ws
local bot = M.character("Bot1", V3.new(0, 10, -40), bots)

local ic = M.new("LocalScript"); ic.Name = "ItemClient"
M.run(game, s("StarterPlayer.StarterPlayerScripts.ItemClient"), ic, mods, {
	RaycastParams = { new = function() return {} end }, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, Vector2 = V2, Ray = roblox.Ray,
})
local function frames(n) for _ = 1, n do M.advance(1 / 60) game.RunService.RenderStepped:Fire(1 / 60) end end
local function tool(id, name)
	local t = M.new("Tool"); t.Name = name; t:SetAttribute("ItemId", id)
	rawget(t, "__p").Activated = M.Signal(); rawget(t, "__p").Deactivated = M.Signal()
	local h = M.new("Part"); h.Name = "Handle"; h.CFrame = CF.new(1.5, 10.5, -1); h.Parent = t
	return t
end
local function lastSent(phase) for i = #sent, 1, -1 do local m = sent[i] if m[2] and m[2].phase == phase then return m end end return nil end

-- BOW
local bow = tool("Bow", "Bow"); bow.Parent = char
frames(2)
local gui = pg:FindFirstChild("SOPAimGui")
M.check(gui ~= nil and gui.Enabled == true, "client: reticle shows when a bow is equipped")
bow.Activated:Fire()
M.check(lastSent("start") ~= nil, "client: pressing starts the draw (server told)")
frames(30)
local beam = ws.Terrain:FindFirstChild("SOPAimArc")
M.check(beam ~= nil and beam.Enabled == true, "client: the white arc is drawn while drawing")
M.check(beam and beam.CurveSize0 and beam.CurveSize0 > 0, "client: the arc has a curve")
M.check(hum.AutoRotate == false and hum.CameraOffset.X > 1, "client: over-the-shoulder camera + body faces the camera while drawing")
M.check(UIS.MouseBehavior == roblox.Enum.MouseBehavior.LockCenter, "client: PC mouse aims (locked to the reticle) while drawing")
frames(40)
bow.Deactivated:Fire()
local f = lastSent("fire")
M.check(f ~= nil and f[1] == "Bow", "client: release fires")
if f then
	local a = f[2]
	M.check(typeof(a.origin) == "Vector3" and typeof(a.dir) == "Vector3" and math.abs(a.dir.Magnitude - 1) < 1e-3, "client: fire sends origin + unit direction")
	M.check(a.charge >= 0.99, ("client: a 1.2 s hold = full charge (%.2f)"):format(a.charge))
	M.check((a.origin - head.Position).Magnitude < 8, "client: origin near the shooter (server accepts it)")
end
M.check(beam.Enabled == false and hum.AutoRotate == true and UIS.MouseBehavior == roblox.Enum.MouseBehavior.Default, "client: camera, mouse and body restored after the shot")
local fxf = ws:FindFirstChild("SOPItemFX")
M.check(fxf ~= nil and #fxf:GetChildren() >= 1, "client: the shooter sees the arrow instantly")
-- server echo of our own arrow + hit, and another player's arrow
FX.OnClientEvent:Fire("proj", 11, "Bow", f[2].origin, f[2].dir * 175, 75, char, 7, f[2].nonce)
local before = #fxf:GetChildren()
FX.OnClientEvent:Fire("proj", 12, "Bow", V3.new(0, 10, -80), V3.new(0, 10, 150), 75, bot, 0, 0)
M.check(#fxf:GetChildren() == before + 1, "client: our own echo is not drawn twice; someone else's arrow is drawn")
frames(10)
FX.OnClientEvent:Fire("projEnd", 12, V3.new(0, 10, -20), V3.new(0, 1, 0), "char", char)
FX.OnClientEvent:Fire("hit", "Bow", V3.new(0, 11, 0), char, 0, 60)
FX.OnClientEvent:Fire("projEnd", 11, V3.new(0, 0, -50), V3.new(0, 1, 0), "world", ws.Terrain)
frames(30)
M.check(#M.errors == 0, "client: proj / projEnd / hit effects run without errors")
-- cooldown: an instant second draw is ignored client side
local nStart = 0 for _, m in ipairs(sent) do if m[2] and m[2].phase == "start" then nStart += 1 end end
bow.Activated:Fire(); bow.Deactivated:Fire()
local nStart2 = 0 for _, m in ipairs(sent) do if m[2] and m[2].phase == "start" then nStart2 += 1 end end
M.check(nStart2 == nStart, "client: no new draw during the 0.75 s cooldown")
-- unequip mid-draw cancels cleanly
M.advance(1)
bow.Activated:Fire(); frames(5)
bow.Parent = P.Backpack
frames(2)
M.check(lastSent("cancel") ~= nil and beam.Enabled == false and gui.Enabled == false and hum.AutoRotate == true, "client: unequipping mid-draw cancels and restores everything")

-- SWORD
local sword = tool("Sword", "Sword"); sword.Parent = char
frames(2)
M.check(gui.Enabled == false, "client: no reticle for the sword")
sword.Activated:Fire()
M.check(lastSent("swing") ~= nil, "client: click swings")
local n1 = 0 for _, m in ipairs(sent) do if m[2] and m[2].phase == "swing" then n1 += 1 end end
frames(40) -- holding: auto-swing after the cooldown
local n2 = 0 for _, m in ipairs(sent) do if m[2] and m[2].phase == "swing" then n2 += 1 end end
M.check(n2 == n1 + 1, ("client: holding keeps swinging at the cooldown rate (%d -> %d in 0.67 s)"):format(n1, n2))
sword.Deactivated:Fire()
FX.OnClientEvent:Fire("swing", "Sword", bot, 1)
sword.Parent = P.Backpack; frames(2)

-- ENERGY DRINK
local can = tool("EnergyDrink", "Energy Drink"); can.Parent = char
frames(2)
can.Activated:Fire()
M.check(lastSent("use") ~= nil and lastSent("use")[1] == "EnergyDrink", "client: click drinks")
FX.OnClientEvent:Fire("use", "EnergyDrink", char)
FX.OnClientEvent:Fire("energy", char, 8)
can.Parent = nil; frames(2)

-- SHIELD
local shield = tool("Shield", "Shield"); shield.Parent = char
frames(2); shield.Activated:Fire()
M.check(lastSent("use")[1] == "Shield", "client: click raises the shield")
FX.OnClientEvent:Fire("shield", char, 4)
FX.OnClientEvent:Fire("block", V3.new(0, 11, 0), char)
shield.Parent = nil; frames(2)

-- SWAPPER (the bot is straight ahead of the camera)
local sw = tool("Swapper", "Swapper"); sw.Parent = char
frames(3)
local prev = gui:FindFirstChild("SOPSwapPreview")
M.check(prev and prev.Adornee == bot, "client: the swap preview highlights the bot under the reticle")
sw.Activated:Fire()
local u = lastSent("use")
M.check(u and u[1] == "Swapper" and u[2].dir and u[2].dir:Dot((bot.HumanoidRootPart.Position - head.Position).Unit) > 0.99, "client: swap sends the direction to that bot")
FX.OnClientEvent:Fire("swap", V3.new(0, 10, 0), V3.new(0, 10, -40), char, bot)
sw.Parent = nil; frames(2)
-- respawn: new character re-hooks
local c2 = M.character("Me", V3.new(0, 10, 0), ws)
local h2 = M.new("Part"); h2.Name = "Head"; h2.CFrame = CF.new(0, 11.5, 0); h2.Parent = c2
c2.Humanoid.CameraOffset = V3.new(); c2.Humanoid.AutoRotate = true; c2.Humanoid.RigType = roblox.Enum.HumanoidRigType.R6
local an2 = M.new("Animator"); an2.Name = "Animator"; an2.Parent = c2.Humanoid
P.Character = c2; P.CharacterAdded:Fire(c2)
local bow2 = tool("Bow", "Bow"); bow2.Parent = c2
frames(2)
M.check(gui.Enabled == true, "client: after a respawn / kit morph the new body's items work")
print(M.fails == 0 and "ALL PASS" or ("FAILS " .. M.fails), "script errors:", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", e) end

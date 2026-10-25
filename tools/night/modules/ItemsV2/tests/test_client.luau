-- test_client.luau (ItemsV2, Tab lane C2): ItemsV2Client in the lane C fake client world (_testlib/fake.luau) with the
-- real ItemsV2 ItemDefs and SOPIcons: the receive card, pips, used-up break + toast, shield block / broken / glow,
-- feather flap + embers, slam telegraph ring, target outline, place ghost, fan cone, Turbo buff chip, custom icons only.
local F = require("../../_testlib/fake")
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local V3, CF = roblox.Vector3, roblox.CFrame
local HERE = "/home/user/tab/files/game/night/modules/ItemsV2/"
local check = F.check

local W = F.world()
W.module(W.RS, "SOPIcons", "/home/user/tab/files/game/night/modules/Shared/SOPIcons.lua")
local is = F.new("Folder", { Name = "ItemSystem" }) is.Parent = W.RS
W.module(is, "ItemDefs", HERE .. "ItemDefs.lua")
local v2ev = F.new("RemoteEvent", { Name = "ItemsV2Event" }) v2ev.Parent = W.RS
local rem = F.new("Folder", { Name = "ItemRemotes" }) rem.Parent = W.RS
local fx = F.new("RemoteEvent", { Name = "ItemFX" }) fx.Parent = rem
local bots = F.new("Folder", { Name = "Bots" }) bots.Parent = W.Workspace
local rayHit = nil
function W.Workspace:Raycast(o, d) return rayHit end
local p = W.client("Nguyen", { touch = true })
W.cam.CFrame = CF.new(0, 5, 8) -- identity rotation looks down -Z (Lune's CFrame.lookAt returned +Z here)
W.run(W.script(W.SSS, "ItemsV2Client", HERE .. "ItemsV2Client.lua", "LocalScript"))
F.advance(0.5)
local C = W.G.SOPItemsV2Client
local gui = p.PlayerGui:FindFirstChild("SOPItemsV2")
check(C ~= nil and gui ~= nil, "client: SOPItemsV2 ScreenGui made (ResetOnSpawn off)")
-- the fake world does not derive Position from CFrame (real Roblox does): keep both in step
local function place(part, cf) part.CFrame = cf part.Position = cf.Position end
local function hb(n) for _ = 1, (n or 1) do W.RunService.__ev.Heartbeat:Fire(1 / 60) F.advance(1 / 60) end end
local Icons = W.req(W.RS.SOPIcons)
local Defs = W.req(is.ItemDefs)

-- receive card -> v254: getting an item NEVER pops the card; it shows only while hovered / held (_G.SOPItemCard)
v2ev.OnClientEvent:Fire("card", "Shield", false)
F.flush()
local card = gui.Card
check(card.Visible == false, "v254: card hidden on pickup (no auto pop-up)")
local IC = W.G.SOPItemCard
check(IC ~= nil and IC.show("Shield", "Hotbar") == true and card.Visible and card.ItemName.Text == "SHIELD" and card.Verb.Text == "hold to block all knockback", "card on hover/hold: SHIELD + its verb line")
check(card.Icon.Image ~= "" and card.Icon.Image == Icons.get("act_shield"), "card: the item's own uploaded icon (act_shield)")
check(card.Refill.Visible == false and card.Rarity.BackgroundColor3 == Defs.RarityColor.Rare, "card: rarity stripe (Rare blue), no refill chip")
F.advance(2.6)
check(card.Visible == true, "v254: card stays while still hovered / held")
IC.hide("Hotbar")
check(card.Visible == false, "v254: card hides on leave / release")
v2ev.OnClientEvent:Fire("card", "Longbow", true)
F.flush()
check(card.Visible == false, "v254: a duplicate (+REFILL) doesn't pop the card either")

-- pips for the held item
local char = p.Character
local bow = F.new("Tool", { Name = "Longbow" }) bow:SetAttribute("ItemId", "Longbow") bow:SetAttribute("Uses", 5) bow:SetAttribute("MaxUses", 5)
local bh = F.new("Part", { Name = "Handle" }) bh.Parent = bow
bow.Parent = char
hb(2)
local function filled() local n, t = 0, 0 for _, c in ipairs(gui.Pips:GetChildren()) do if c.ClassName == "Frame" then t += 1 if c:GetAttribute("Filled") then n += 1 end end end return n, t end
local n, tot = filled()
check(gui.Pips.Visible and n == 5 and tot == 5, "pips: 5 gold pips for 5 arrows")
bow:SetAttribute("Uses", 3) hb(1)
n, tot = filled()
check(n == 3 and tot == 5, "pips: 3 of 5 after two shots")

-- used up: break effect + toast
local before = #W.Workspace:GetChildren()
v2ev.OnClientEvent:Fire("usedUp", "Longbow", char, V3.new(0, 4, 0), "uses")
F.flush()
local shards = 0 for _, c in ipairs(W.Workspace:GetChildren()) do if c.Name == "SOPShard" then shards += 1 end end
check(shards == 8, "used up: 8 shards fly out of the item (it breaks visibly)")
check(gui.Toast.Visible and gui.Toast.Text.Text == "LONGBOW used up", "used up: the toast 'LONGBOW used up'")
F.advance(1.7)
check(gui.Toast.Visible == false, "used up: toast fades after 1.6 s")
bow.Parent = nil hb(1)
check(gui.Pips.Visible == false, "pips hide when nothing with charges is held")

-- shield: glow when raised, BLOCK! pop on a blocked hit, BROKEN
local sh = F.new("Tool", { Name = "Shield" }) sh:SetAttribute("ItemId", "Shield") sh:SetAttribute("MeterState", "ready")
local shh = F.new("Part", { Name = "Handle" }) shh.Position = V3.new(1, 4, -1) shh.Parent = sh
sh.Parent = char
hb(8)
sh:SetAttribute("MeterState", "active") hb(8)
check(shh:FindFirstChild("SOPRimGlow") ~= nil, "shield raised: light-blue rim glow")
sh:SetAttribute("MeterBlockSeq", 1) hb(8)
check(shh:FindFirstChild("SOPPop") ~= nil, "shield: a blocked hit pops 'BLOCK!' (+ sparks + clang)")
sh:SetAttribute("MeterState", "broken") hb(8)
local bb = nil for _, c in ipairs(shh:GetChildren()) do if c.Name == "SOPPop" then bb = c end end
check(shh:FindFirstChild("SOPRimGlow") == nil and bb ~= nil, "shield broken: glow off, BROKEN pop + shards")
sh.Parent = nil

-- feather flap + embers while gliding
v2ev.OnClientEvent:Fire("flap", char, 20) F.flush()
local poofs = 0 for _, c in ipairs(W.Workspace:GetChildren()) do if c.Name == "SOPPoof" then poofs += 1 end end
check(poofs >= 1, "feather: a flap bursts embers + a glow puff")
v2ev.OnClientEvent:Fire("glide", char, true) F.flush()
check(char.HumanoidRootPart:FindFirstChild("SOPEmbers") ~= nil, "feather: ember trail while gliding")
v2ev.OnClientEvent:Fire("glide", char, false) F.flush()
check(char.HumanoidRootPart:FindFirstChild("SOPEmbers") == nil, "feather: trail off when the glide ends")

-- slam telegraph: the real 8-stud reach, for the wind-up time
fx.OnClientEvent:Fire("swing", "SlamHammer", char, 1) F.flush()
local ringP = nil for _, c in ipairs(W.Workspace:GetChildren()) do if c.Name == "SOPRing" then ringP = c end end
check(ringP ~= nil and math.abs(ringP.Size.Y - 16) < 0.01, "slam hammer: a floor ring at exactly the 8-stud reach during the wind-up")
F.advance(0.5)
local still = false for _, c in ipairs(W.Workspace:GetChildren()) do if c.Name == "SOPRing" then still = true end end
check(not still, "slam hammer: the ring is gone when the slam lands (0.45 s)")
fx.OnClientEvent:Fire("swing", "Sword", char, 1) F.flush()
ringP = nil for _, c in ipairs(W.Workspace:GetChildren()) do if c.Name == "SOPRing" then ringP = c end end
check(ringP == nil, "a Sword swing draws no slam ring")

-- target outline for the Swap Blaster / Freeze Ray
local foe = F.new("Model", { Name = "Foe" })
local fr = F.new("Part", { Name = "HumanoidRootPart" }) place(fr, CF.new(0, 3, -30)) fr.Parent = foe
local fh = F.new("Humanoid", { Name = "Humanoid" }) fh.Parent = foe
foe.Parent = bots
local root = char.HumanoidRootPart
place(root, CF.new(0, 3, 0))
local head = char:FindFirstChild("Head") or root
local sb = F.new("Tool", { Name = "Swap Blaster" }) sb:SetAttribute("ItemId", "SwapBlaster") sb:SetAttribute("Uses", 1)
sb.Parent = char
hb(2)
local hl = gui:FindFirstChild("SOPTargetOutline")
check(hl ~= nil and hl.Adornee == foe and hl.OutlineColor == roblox.Color3.fromRGB(175, 120, 255), "swap blaster: the bot in your cone is outlined purple before you fire")
place(fr, CF.new(40, 3, 0)) hb(2)
check(gui:FindFirstChild("SOPTargetOutline") == nil, "swap blaster: nobody in the cone = no outline")
sb.Parent = nil
local fz = F.new("Tool", { Name = "Freeze Ray" }) fz:SetAttribute("ItemId", "FreezeRay") fz:SetAttribute("Uses", 2)
fz.Parent = char place(fr, CF.new(0, 3, -20)) hb(2)
hl = gui:FindFirstChild("SOPTargetOutline")
check(hl ~= nil and hl.OutlineColor == roblox.Color3.fromRGB(150, 225, 255), "freeze ray: ice-blue outline")
place(fr, CF.new(0, 3, -60)) hb(2)
check(gui:FindFirstChild("SOPTargetOutline") == nil, "freeze ray: beyond its 45-stud range = no outline")
fz.Parent = nil

-- place ghost
rayHit = { Position = V3.new(0, 0, -3), Instance = nil, Normal = V3.new(0, 1, 0) }
local pad = F.new("Tool", { Name = "Launch Pad" }) pad:SetAttribute("ItemId", "LaunchPad") pad:SetAttribute("Uses", 1)
pad.Parent = char hb(2)
local g = W.Workspace:FindFirstChild("SOPPlaceGhost")
check(g ~= nil and math.abs(g.Size.Y - 4) < 0.01, "launch pad: a 4-stud ghost pad where it will land")
pad.Parent = nil hb(1)
check(W.Workspace:FindFirstChild("SOPPlaceGhost") == nil, "ghost gone when the pad is put away")

-- fan cone + Turbo buff chip
local fan = F.new("Tool", { Name = "Gust Fan" }) fan:SetAttribute("ItemId", "GustFan") fan.Parent = char
fx.OnClientEvent:Fire("gust", "GustFan", char, 3, 22) hb(2)
check(W.Workspace:FindFirstChild("SOPFanCone") ~= nil, "gust fan: the cone outline shows on the floor while blowing")
fx.OnClientEvent:Fire("gustEnd", "GustFan", char) hb(2)
check(W.Workspace:FindFirstChild("SOPFanCone") == nil, "gust fan: cone gone when the wind stops")
fan.Parent = nil
fx.OnClientEvent:Fire("energy", char, 8) hb(2)
check(gui.Buff.Visible and gui.Buff.Text.Text == "TURBO 8s", "turbo soda: buff chip 'TURBO 8s'")
F.advance(5) hb(1)
check(gui.Buff.Text.Text == "TURBO 3s", "turbo soda: counts down")
F.advance(3.2) hb(1)
check(gui.Buff.Visible == false, "turbo soda: chip gone when the boost ends")

-- a miss still shows and sounds: target items fizzle a beam along the aim, place items puff
fx.OnClientEvent:Fire("miss", "FreezeRay", "No one in range") F.flush()
local mb = W.Workspace:FindFirstChild("SOPMissBeam")
check(mb ~= nil and mb.Color == roblox.Color3.fromRGB(150, 225, 255) and math.abs(mb.Size.Z - 30) < 0.01, "freeze ray miss: an ice-blue fizzle beam along the aim (30 studs)")
F.advance(0.4)
check(W.Workspace:FindFirstChild("SOPMissBeam") == nil, "miss beam fades out")
local p0 = 0 for _, c in ipairs(W.Workspace:GetChildren()) do if c.Name == "SOPPoof" then p0 += 1 end end
fx.OnClientEvent:Fire("miss", "LaunchPad", "No ground there") F.flush()
local p1 = 0 for _, c in ipairs(W.Workspace:GetChildren()) do if c.Name == "SOPPoof" then p1 += 1 end end
check(p1 == p0 + 1 and C.lastMiss == "LaunchPad", "launch pad with no ground: a grey puff at the hand")

-- custom icons only: every image the client sets is an rbxassetid from ICON-IDS; no emoji in any shown text
local src = fs.readFile(HERE .. "ItemsV2Client.lua")
local code = src:gsub("%-%-[^\n]*", "")
local nonAscii = code:find("[\128-\255]")
check(nonAscii == nil, "no emoji / non-ASCII characters in any text the client shows")
check(not code:find("rbxasset://textures", 1, true), "no Roblox default textures")
F.done("ItemsV2 client")

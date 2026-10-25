-- v92 live smoke: published sources carry the v92 fixes, every server module requires, 0 log errors, and the real engine
-- confirms the BounceTrap bug (reading PrimaryPart on an Accessory throws) and that the v92 lookup finds the character.
local SSS=game:GetService("ServerScriptService"); local LS=game:GetService("LogService"); local SP=game:GetService("StarterPlayer")
local function has(inst, s) return inst ~= nil and string.find(inst.Source, s, 1, true) ~= nil end
local marks = {
  bounce = has(SSS:FindFirstChild("ItemHandler"), "local targetRoot = tm:FindFirstChild(\"HumanoidRootPart\") or tm.PrimaryPart"),
  pull91 = has(SSS:FindFirstChild("ItemHandler"), "pullToward(oroot, root.Position, 70, knocker) -- v91"),
  nan = has(SSS:FindFirstChild("KitAbilityHandler"), "v92: NaN passed the range check"),
  morph = has(SSS:FindFirstChild("KitMorph"), "tools, equipped = {}, nil"),
  credit = has(SSS:FindFirstChild("RoundSystem"), "knocker = (p.deadBody and KnockTag:getLast(p.deadBody)) or KnockTag:getLast(model)"),
  grapple = has(SP.StarterPlayerScripts:FindFirstChild("KitAbilityUI"), "local function dropGrapple()"),
  necro91 = has(SSS:FindFirstChild("Necromancer"), "local function grantFromDeathOf(victim)"),
}
local mods, bad = 0, 0
for _,d in ipairs(SSS:GetDescendants()) do
  if d:IsA("ModuleScript") then mods+=1 local ok,e=pcall(require,d) if not ok then bad+=1 print("REQFAIL",d:GetFullName(),tostring(e)) end end
end
-- real engine: the old line threw on a hat handle; the new lookup resolves the character
local ch = Instance.new("Model") ch.Name = "Probe"
local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Parent = ch
local acc = Instance.new("Accessory") acc.Parent = ch
local handle = Instance.new("Part") handle.Name = "Handle" handle.Parent = acc
ch.Parent = workspace
local oldOk = pcall(function() local hit = handle return hit.Parent and (hit.Parent:FindFirstChild("HumanoidRootPart") or hit.Parent.PrimaryPart) end)
local newRoot
local newOk = pcall(function()
  local hit = handle
  local tm = hit.Parent
  if tm and not tm:IsA("Model") then tm = tm.Parent end
  if not (tm and tm:IsA("Model")) then return end
  newRoot = tm:FindFirstChild("HumanoidRootPart") or tm.PrimaryPart
end)
ch:Destroy()
local errs = 0
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 print("ERR",m.message) end end
local parts = {}
for k,v in pairs(marks) do table.insert(parts, k .. "=" .. tostring(v)) end
table.sort(parts)
return string.format("marks: %s | modules %d, require fails %d | old hat lookup threw=%s, new lookup ok=%s found root=%s | log errors %d",
  table.concat(parts, " "), mods, bad, tostring(not oldOk), tostring(newOk), tostring(newRoot == root), errs)

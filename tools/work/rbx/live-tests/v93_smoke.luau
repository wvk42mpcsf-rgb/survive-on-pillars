-- v93 live smoke: published sources carry the v93 fixes (Void Pull clamp, Black Hole BodyVelocity for players, no solo win),
-- every server module requires, 0 log errors.
local SSS=game:GetService("ServerScriptService"); local LS=game:GetService("LogService")
local function has(inst, s) return inst ~= nil and string.find(inst.Source, s, 1, true) ~= nil end
local marks = {
  void93 = has(SSS:FindFirstChild("KitAbilityHandler"), "voidPullToward(e.root, myRoot.Position, (def.power or 55)"),
  hole93 = has(SSS:FindFirstChild("ItemHandler"), "bv.Name = \"SOPBlackHolePull\""),
  solo93 = has(SSS:FindFirstChild("RoundSystem"), "local hadOpponents = #participants >= 2"),
  pull91 = has(SSS:FindFirstChild("ItemHandler"), "pullToward(oroot, root.Position, 70, knocker) -- v91"),
  nan92 = has(SSS:FindFirstChild("KitAbilityHandler"), "v92: NaN passed the range check"),
  credit92 = has(SSS:FindFirstChild("RoundSystem"), "knocker = (p.deadBody and KnockTag:getLast(p.deadBody)) or KnockTag:getLast(model)"),
}
local mods, bad = 0, 0
for _,d in ipairs(SSS:GetDescendants()) do
  if d:IsA("ModuleScript") then mods+=1 local ok,e=pcall(require,d) if not ok then bad+=1 print("REQFAIL",d:GetFullName(),tostring(e)) end end
end
-- real engine: a server-made BodyVelocity parents to a character root (the mover the knockback items already use)
local ch = Instance.new("Model") ch.Name = "Probe"
local root = Instance.new("Part") root.Name = "HumanoidRootPart" root.Parent = ch
ch.Parent = workspace
local bvOk = pcall(function() local bv = Instance.new("BodyVelocity") bv.Name = "SOPBlackHolePull" bv.Velocity = Vector3.new(0,0,-50) bv.MaxForce = Vector3.new(1e5,1e5,1e5) bv.P = 3000 bv.Parent = root end)
local zeroUnitNaN = (function() local u = Vector3.new(0,0,0).Unit return u.X ~= u.X end)()
ch:Destroy()
local errs = 0
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 print("ERR",m.message) end end
local parts = {}
for k,v in pairs(marks) do table.insert(parts, k .. "=" .. tostring(v)) end
table.sort(parts)
return string.format("marks: %s | modules %d, require fails %d | BodyVelocity ok=%s, zero .Unit is NaN=%s | log errors %d",
  table.concat(parts, " "), mods, bad, tostring(bvOk), tostring(zeroUnitNaN), errs)

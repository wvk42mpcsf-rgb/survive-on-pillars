-- v94 live smoke: published sources carry the v94 fixes, earlier marks still there, every server module requires, 0 log errors.
local SSS=game:GetService("ServerScriptService"); local SG=game:GetService("StarterGui"); local LS=game:GetService("LogService")
local function has(inst, s) return inst ~= nil and string.find(inst.Source, s, 1, true) ~= nil end
local marks = {
  quest94 = has(SSS:FindFirstChild("DailyQuestManager"), "if d ~= lastDay then"),
  bp94 = has(SG.BattlePassUI:FindFirstChild("BattlePassView"), "if lvl >= TIERS then xpBar.set(1, \"MAX!\")"),
  conf94 = has(SG:FindFirstChild("CelebrationParticles"), "text:sub(1, #player.Name + 1)"),
  mark94 = has(SG:FindFirstChild("DeathMarker"), "text:sub(1, #plr.Name + 1)"),
  float94 = has(SG:FindFirstChild("FloatingText"), "SOPFloatingText"),
  void93 = has(SSS:FindFirstChild("KitAbilityHandler"), "voidPullToward(e.root, myRoot.Position, (def.power or 55)"),
  solo93 = has(SSS:FindFirstChild("RoundSystem"), "local hadOpponents = #participants >= 2"),
}
local mods, bad = 0, 0
for _,d in ipairs(SSS:GetDescendants()) do
  if d:IsA("ModuleScript") then mods+=1 local ok,e=pcall(require,d) if not ok then bad+=1 print("REQFAIL",d:GetFullName(),tostring(e)) end end
end
-- the Flight modules (const syntax) load on the real engine
local fl=0 for _,m in ipairs(game.StarterPlayer.StarterCharacterScripts.Flight.Modules:GetChildren()) do if m:IsA("ModuleScript") then local ok=pcall(require,m) if not ok then fl+=1 end end end
local errs = 0
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 print("ERR",m.message) end end
local parts = {}
for k,v in pairs(marks) do table.insert(parts, k .. "=" .. tostring(v)) end
table.sort(parts)
return string.format("marks: %s | modules %d, require fails %d | flight module fails %d | log errors %d", table.concat(parts, " "), mods, bad, fl, errs)

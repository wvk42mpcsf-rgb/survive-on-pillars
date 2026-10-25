
-- test_v322_sloth_anims.luau <built.rbxl> <base.rbxl> (Tab, Oct 18 2026): v322 = custom Sloth animations in KitRigs.Sloth.Animate only.
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process"); local luau=require("@lune/luau")
local B=roblox.deserializePlace(fs.readFile(process.args[1])); local P=roblox.deserializePlace(fs.readFile(process.args[2]))
local V="/home/user/tab/tasks/bf834b25-7b82-4c98-9e6a-a81fb39ba5da/w/v322"
local NEW=fs.readFile(V.."/Sloth.Animate.v322.lua"); local OLD=fs.readFile(V.."/Sloth.Animate.v321.lua")
local pass,fail=0,0
local function aid(a) local ok,v=pcall(function() return a.AnimationId end) if ok then return tostring(v) end return "" end
local function check(ok,msg) if ok then pass+=1 print("PASS "..msg) else fail+=1 print("FAIL "..msg) end end
local SS=B:GetService("ServerStorage"); local rig=SS:FindFirstChild("KitRigs") and SS.KitRigs:FindFirstChild("Sloth")
check(rig~=nil,"KitRigs.Sloth exists")
if not rig then print("RESULT "..pass.." pass "..fail.." fail") process.exit(1) end
local an=rig:FindFirstChild("Animate")
check(an and an:IsA("LocalScript") and an.Source==NEW,"KitRigs.Sloth.Animate = the v322 source")
check(an and not an.Disabled,"Animate enabled")
check((pcall(luau.compile,NEW)),"v322 Animate source compiles")
for _,cfg in {"idle","walk","run","jump","fall"} do check(an and an:FindFirstChild(cfg)==nil,"no Animate."..cfg.." config override (in-source Sloth defaults play)") end
for _,cfg in {"climb","sit","toolnone"} do check(an and an:FindFirstChild(cfg)~=nil,"Animate."..cfg.." config kept as before") end
for _,id in {"83767823334500","134295316681303","77775897266770","125189323684212","72184833406885","120775396007435"} do check(string.find(NEW,'id = "rbxassetid://'..id..'"',1,true)~=nil,"Sloth anim "..id.." in the Animate defaults") end
check(string.find(NEW,'id = "rbxassetid://83767823334500", weight = 4',1,true)~=nil and string.find(NEW,'id = "rbxassetid://134295316681303", weight = 1',1,true)~=nil,"idle 4 : lazy yawn 1")
for _,id in {"129317238963175","120009372939016","119054173372302"} do check(string.find(NEW,"rbxassetid://"..id,1,true)~=nil,"Hibernate anim id "..id.." in the source") end
check(string.find(NEW,'GetAttribute("SlothImmune")',1,true)~=nil and string.find(NEW,"SetAttribute",1,true)==nil,"Hibernate anim reads SlothImmune and sets no attribute")
local rem=SS:FindFirstChild("SOPv322_Removed")
check(rem and rem:FindFirstChild("Sloth_Animate_v321") and rem.Sloth_Animate_v321.Source==OLD,"original Animate kept in ServerStorage.SOPv322_Removed")
-- config children unchanged in structure
local pan=P:GetService("ServerStorage").KitRigs.Sloth.Animate
local nd=0 for _,c in {"idle","walk","run","jump","fall"} do nd+=1+#pan[c]:GetDescendants() end
check(#an:GetDescendants()==#pan:GetDescendants()-nd,"Animate lost only the 5 configs ("..nd.." instances)")
check(pan.Source==OLD,"base Animate is the v321 source")
for _,n in {"Kangaroo","Tank","Seraph"} do
  local a,b=SS.KitRigs[n].Animate,P:GetService("ServerStorage").KitRigs[n].Animate
  local same=a.Source==b.Source and #a:GetDescendants()==#b:GetDescendants()
  for i,d in a:GetDescendants() do if d:IsA("Animation") then local e=b:FindFirstChild(d.Parent.Name):FindFirstChild(d.Name) same=same and e and aid(e)==aid(d) end end
  check(same,"KitRigs."..n..".Animate unchanged")
end
-- rig body untouched
local function sig(m) local t={} for _,d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(t,d:GetFullName().."|"..tostring(d.Size).."|"..tostring(d.CFrame).."|"..tostring(d.CanCollide)) elseif d:IsA("Motor6D") or d:IsA("Weld") then table.insert(t,d:GetFullName().."|"..tostring(d.C0).."|"..tostring(d.C1)) end end table.sort(t) return table.concat(t,"\n") end
check(sig(rig)==sig(P:GetService("ServerStorage").KitRigs.Sloth),"Sloth rig parts, Motor6Ds and skin welds unchanged")
local h1,h0=rig:FindFirstChildOfClass("Humanoid"),P:GetService("ServerStorage").KitRigs.Sloth:FindFirstChildOfClass("Humanoid")
check(h1.WalkSpeed==h0.WalkSpeed and h1.JumpHeight==h0.JumpHeight and h1.UseJumpPower==h0.UseJumpPower and h1.HipHeight==h0.HipHeight,"Sloth Humanoid numbers unchanged")
-- every other script byte-identical
local function scripts(g) local t={} for _,d in g:GetDescendants() do if d:IsA("LuaSourceContainer") then local k=d:GetFullName() t[k]=(t[k] and t[k].."\0" or "")..d.Source end end return t end
local sb,sp=scripts(B),scripts(P); local changed,added,removed={}, {}, 0
for k,v in sp do if sb[k]==nil then removed+=1 elseif sb[k]~=v then table.insert(changed,k) end end
for k in sb do if sp[k]==nil then table.insert(added,k) end end
check(#changed==1 and changed[1]=="ServerStorage.KitRigs.Sloth.Animate","only KitRigs.Sloth.Animate changed ("..#changed.." changed: "..table.concat(changed,", ")..")")
check(#added==1 and added[1]=="ServerStorage.SOPv322_Removed.Sloth_Animate_v321" and removed==0,"only new script = the kept original ("..table.concat(added,", ")..")")
-- nothing else in the place changed: instance count +2 (folder + kept script)
local kept=rem and rem:FindFirstChild("Sloth_Animate_v321") local kn=kept and #kept:GetDescendants() or -999
local nd2=0 for _,c in {"idle","walk","run","jump","fall"} do nd2+=1+#pan[c]:GetDescendants() end
check(#B:GetDescendants()==#P:GetDescendants()+2+kn-nd2,"instance count = base + folder + kept Animate - 5 configs ("..#B:GetDescendants().." vs "..#P:GetDescendants()..")")
print("RESULT "..pass.." pass "..fail.." fail")

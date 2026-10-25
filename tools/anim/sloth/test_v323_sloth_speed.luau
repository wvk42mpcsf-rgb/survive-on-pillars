-- test_v323_sloth_speed.luau <built.rbxl> <base.rbxl> (Tab, Oct 18 2026): v323 = Sloth walk 12 / sprint 16.5 + re-keyed walk/run + wake fix.
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process"); local luau=require("@lune/luau")
local B=roblox.deserializePlace(fs.readFile(process.args[1])); local P=roblox.deserializePlace(fs.readFile(process.args[2]))
local V="/home/user/tab/tasks/bf834b25-7b82-4c98-9e6a-a81fb39ba5da/w/v323"
local NEW=fs.readFile(V.."/Sloth.Animate.v323.lua"); local OLD=fs.readFile(V.."/Sloth.Animate.v322.lua")
local pass,fail=0,0
local function check(ok,msg) if ok then pass+=1 print("PASS "..msg) else fail+=1 print("FAIL "..msg) end end
local SS,PS=B:GetService("ServerStorage"),P:GetService("ServerStorage")
local km,pkm=B:GetService("ServerScriptService"):FindFirstChild("KitManager"),P:GetService("ServerScriptService"):FindFirstChild("KitManager")
local function lines(s) local t={} for l in string.gmatch(s.."\n","([^\n]*)\n") do table.insert(t,l) end return t end
local a,b=lines(km.Source),lines(pkm.Source)
local diff={} for i=1,math.max(#a,#b) do if a[i]~=b[i] then table.insert(diff,i) end end
check(#a==#b and #diff==1,"KitManager: exactly one line changed ("..#diff..")")
local L=a[diff[1] or 1] or ""
check(string.find(L,'Sloth = {name = "Sloth", walkSpeedBonus = -4, jumpPowerBonus = 5, mass = 0.9}',1,true)~=nil,"that line is Sloth: walkSpeedBonus -4, jump bonus 5 and mass 0.9 unchanged")
check(string.find(b[diff[1] or 1] or "",'walkSpeedBonus = 2, jumpPowerBonus = 5, mass = 0.9',1,true)~=nil,"base line was Sloth +2")
check((pcall(luau.compile,km.Source)),"KitManager compiles")
-- evaluate the Kits table for real: Sloth walk = 16 + bonus = 12, every other kit identical
local function kits(src)
  local s=string.find(src,"KitManager.Kits = {",1,true); local e=string.find(src,"\n}\n",s,true)
  local fn=luau.load("return "..string.sub(src,s+#"KitManager.Kits = ",e+1),{debugName="kits"}); return fn()
end
local kn,kb=kits(km.Source),kits(pkm.Source)
check(16+kn.Sloth.walkSpeedBonus==12 and kn.Sloth.jumpPowerBonus==5 and kn.Sloth.mass==0.9,"Sloth: walk 12, jump bonus 5, mass 0.9")
check(16+kb.Sloth.walkSpeedBonus==18,"base Sloth walk was 18")
local same=true local n=0 for k,v in kb do n+=1 if k~="Sloth" then for f,x in v do if kn[k][f]~=x then same=false end end end end
check(same and n==18,"all other "..(n-1).." kits' numbers unchanged")
local sp=B:GetService("ReplicatedStorage"):FindFirstChild("SOPSprint")
check(sp and string.find(sp.Source,"SpeedMult = 22 / 16,",1,true)~=nil,"sprint is still the shared x22/16 -> Sloth sprint 16.5")
-- Animate
local rig=SS.KitRigs.Sloth; local an=rig.Animate
check(an.Source==NEW,"KitRigs.Sloth.Animate = the v323 source")
check(an:IsA("LocalScript") and not an.Disabled,"Animate enabled")
check((pcall(luau.compile,NEW)),"v323 Animate compiles")
check(string.find(NEW,'rbxassetid://105406363914513',1,true) and string.find(NEW,'rbxassetid://92598667620634',1,true) and not string.find(NEW,'77775897266770',1,true) and not string.find(NEW,'125189323684212',1,true),"walk/run use the re-keyed ids (old ids gone)")
for _,id in {"83767823334500","134295316681303","72184833406885","120775396007435","129317238963175","120009372939016","119054173372302"} do check(string.find(NEW,id,1,true)~=nil,"anim "..id.." unchanged in the source") end
check(string.find(NEW,"local SOP_RUN_ON, SOP_RUN_OFF = 14.7, 13.7",1,true)~=nil,"run thresholds 14.7 / 13.7")
check(string.find(NEW,"math.clamp(speed / 12 * 2.0, 0.5, 2.4)",1,true) and string.find(NEW,"math.clamp(speed / 16.5 * 1.6, 0.6, 2.4)",1,true),"playback walk speed/12*2.0, run speed/16.5*1.6")
check(string.find(NEW,"SetAttribute",1,true)==nil,"Animate still sets no attribute")
local pan=PS.KitRigs.Sloth.Animate
check(pan.Source==OLD,"base Animate is the v322 source")
local function kids(x) local t={} for _,d in x:GetDescendants() do table.insert(t,d:GetFullName()) end table.sort(t) return table.concat(t,"|") end
check(kids(an)==kids(pan),"Animate's children unchanged")
local function sig(m) local t={} for _,d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(t,d:GetFullName().."|"..tostring(d.Size).."|"..tostring(d.CFrame).."|"..tostring(d.CanCollide)) elseif d:IsA("JointInstance") then table.insert(t,d:GetFullName().."|"..tostring(d.C0).."|"..tostring(d.C1)) end end table.sort(t) return table.concat(t,"\n") end
check(sig(rig)==sig(PS.KitRigs.Sloth),"Sloth rig parts and joints unchanged")
local h1,h0=rig:FindFirstChildOfClass("Humanoid"),PS.KitRigs.Sloth:FindFirstChildOfClass("Humanoid")
check(h1.WalkSpeed==h0.WalkSpeed and h1.JumpHeight==h0.JumpHeight and h1.UseJumpPower==h0.UseJumpPower and h1.HipHeight==h0.HipHeight,"Sloth rig Humanoid properties unchanged (speed comes from KitManager)")
for _,nm in {"Kangaroo","Tank","Seraph"} do check(SS.KitRigs[nm].Animate.Source==PS.KitRigs[nm].Animate.Source,"KitRigs."..nm..".Animate unchanged") end
local rem=SS:FindFirstChild("SOPv323_Removed")
check(rem and rem:FindFirstChild("KitManager_v322") and rem.KitManager_v322.Source==pkm.Source,"original KitManager kept in SOPv323_Removed")
check(rem and rem:FindFirstChild("Sloth_Animate_v322") and rem.Sloth_Animate_v322.Source==OLD and rem.Sloth_Animate_v322.Disabled,"original Animate kept (disabled) in SOPv323_Removed")
local function scripts(g) local t={} for _,d in g:GetDescendants() do if d:IsA("LuaSourceContainer") then local k=d:GetFullName() t[k]=(t[k] and t[k].."\0" or "")..d.Source end end return t end
local sb,spp=scripts(B),scripts(P); local changed,added,removed={}, {}, 0
for k,v in spp do if sb[k]==nil then removed+=1 elseif sb[k]~=v then table.insert(changed,k) end end
for k in sb do if spp[k]==nil then table.insert(added,k) end end
table.sort(changed) table.sort(added)
check(#changed==2 and changed[1]=="ServerScriptService.KitManager" and changed[2]=="ServerStorage.KitRigs.Sloth.Animate","only KitManager + KitRigs.Sloth.Animate changed ("..table.concat(changed,", ")..")")
check(#added==2 and removed==0,"only new scripts = the 2 kept originals ("..table.concat(added,", ")..")")
local kn2=(rem and rem:FindFirstChild("KitManager_v322") and rem:FindFirstChild("Sloth_Animate_v322")) and (#rem.KitManager_v322:GetDescendants()+#rem.Sloth_Animate_v322:GetDescendants()) or -999
check(#B:GetDescendants()==#P:GetDescendants()+3+kn2,"instance count = base + folder + 2 kept scripts ("..#B:GetDescendants().." vs "..#P:GetDescendants()..")")
print("RESULT "..pass.." pass "..fail.." fail")

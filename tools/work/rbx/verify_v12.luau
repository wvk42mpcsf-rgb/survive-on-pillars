
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local luau=require("@lune/luau")
local function load(f) return roblox.deserializePlace(fs.readFile(f)) end
local a=load("/home/user/tab/files/game/surviveonpillars-TEST-pre-v12.rbxl")
local b=load("/home/user/tab/files/game/surviveonpillars-TEST.rbxl")
local function scripts(g) local t={} for _,d in g:GetDescendants() do if d:IsA("LuaSourceContainer") then t[d:GetFullName()]=d.Source end end return t end
local sa,sb=scripts(a),scripts(b)
local na,nb,bad=0,0,0
for k in sa do na+=1 if sb[k]==nil then print("LOST",k) end end
for k,src in sb do nb+=1
  if sa[k]==nil then print("NEW",k) elseif sa[k]~=src then print("CHANGED",k) end
  local ok,err=pcall(luau.compile,src) if not ok then if sa[k]~=src then bad+=1 print("COMPILE FAIL (edited)",k,err) else print("pre-existing compile fail (untouched)",k) end end
end
local ca,cb=0,0 for _ in a:GetDescendants() do ca+=1 end for _ in b:GetDescendants() do cb+=1 end
print("scripts pre-v12",na,"now",nb,"compile failures in edited/new",bad, "instances", ca, cb)
print("ShopRewardGranted", b:GetService("ReplicatedStorage"):FindFirstChild("ShopRewardGranted"))

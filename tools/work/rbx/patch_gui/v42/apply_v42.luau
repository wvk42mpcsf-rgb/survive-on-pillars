-- apply_v42.luau (Tab, Oct 10 2026): barrier icons only near the wall. Visuals only. TEST = v41.
local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local FILE="/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game=roblox.deserializePlace(fs.readFile(FILE))
local b=game.Workspace.Arena.ArenaBarrier
local nImg,nParts=0,0
for _,p in b:GetChildren() do
  if p:IsA("BasePart") then nParts+=1
    p:AddTag("SOP_Barrier")
    local sg=p:FindFirstChild("BarrierSigns") if sg then sg.Enabled=false for _,c in sg:GetChildren() do if c:IsA("ImageLabel") then c.ImageTransparency=1 nImg+=1 end end end
    local fg=p:FindFirstChild("BarrierFlash") if fg then fg.Enabled=false end
  end
end
local old=game.StarterGui:FindFirstChild("BarrierAlert") assert(old and old:IsA("LocalScript"),"no BarrierAlert")
old.Disabled=true
local sps=game.StarterPlayer.StarterPlayerScripts
assert(not sps:FindFirstChild("BarrierProximity"),"already applied")
local ls=roblox.Instance.new("LocalScript") ls.Name="BarrierProximity"
ls.Source=fs.readFile("/home/user/tab/work/rbx/patch_gui/v42/BarrierProximity.lua")
ls:SetAttribute("FullDist",6) ls:SetAttribute("FadeDist",12) ls:SetAttribute("PatchSize",24) ls:SetAttribute("IconStuds",6) ls:SetAttribute("ScanHz",10) ls:SetAttribute("MaxOpacity",0.9)
ls.Parent=sps
fs.writeFile(FILE, roblox.serializePlace(game))
print("parts",nParts,"icons hidden",nImg)

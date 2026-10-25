local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST-v232backup.rbxl"))
local Vector3=roblox.Vector3
local items=game:GetService("ServerStorage").Items
local function f3(v) return string.format("(%.2f,%.2f,%.2f)",v.X,v.Y,v.Z) end
for _,n in {"Sword","Swapper","Shield","Bow","Energy Drink","Fireball","Hammer","Jump Pad","Banana Peel","Gravity Bomb","Feather","Wind Fan","Grappling Hook","Freeze Ray"} do
  local t=items:FindFirstChild(n)
  if t then
    local g=t.Grip
    local h=t:FindFirstChild("Handle")
    print(n, "GripPos",f3(g.Position),"look",f3(g.LookVector),"up",f3(g.UpVector),"handle",h and f3(h.Size), h and h.Transparency, "drop",t.CanBeDropped,"tip",t.ToolTip)
    local lo,hi=nil,nil
    for _,p in t:GetDescendants() do if p:IsA("BasePart") and p~=h then
      local rel=h.CFrame:ToObjectSpace(p.CFrame)
      local mn=rel.Position
      lo = lo and Vector3.new(math.min(lo.X,mn.X),math.min(lo.Y,mn.Y),math.min(lo.Z,mn.Z)) or mn
      hi = hi and Vector3.new(math.max(hi.X,mn.X),math.max(hi.Y,mn.Y),math.max(hi.Z,mn.Z)) or mn
    end end
    if lo then print("   part centers rel handle min",f3(lo),"max",f3(hi)) end
  end
end
local h=items:FindFirstChild("Sword"):FindFirstChild("Handle")
for k,v in {"Anchored","CanCollide","Massless","CanTouch","CanQuery"} do print(v, h[v]) end


-- Build Roblox KeyframeSequences from baked joint values (pitch,yaw,roll[,x,y,z]) in character space.
-- usage: lune run build_ks.luau <baked.json> <outdir> [place.rbxl rigPath]  (rig motors' C0 rotations are used when given)
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local serde=require("@lune/serde"); local process=require("@lune/process")
local I=roblox.Instance; local CFrame=roblox.CFrame; local Enum=roblox.Enum; local Vector3=roblox.Vector3
local baked=serde.decode("json", fs.readFile(process.args[1])); local outdir=process.args[2]
local function M(r00,r01,r02,r10,r11,r12,r20,r21,r22) return CFrame.new(0,0,0,r00,r01,r02,r10,r11,r12,r20,r21,r22) end
local Q={ Torso=M(-1,0,0,0,0,1,0,1,0), Head=M(-1,0,0,0,0,1,0,1,0), ["Right Arm"]=M(0,0,1,0,1,0,-1,0,0), ["Left Arm"]=M(0,0,-1,0,1,0,1,0,0),
          ["Right Leg"]=M(0,0,1,0,1,0,-1,0,0), ["Left Leg"]=M(0,0,-1,0,1,0,1,0,0) }
local src="standard R6"
if process.args[3] then
  local game=roblox.deserializePlace(fs.readFile(process.args[3]))
  local rig=game
  for seg in string.gmatch(process.args[4], "[^%.]+") do rig=rig:FindFirstChild(seg); assert(rig, "rig path not found: "..seg) end
  for _,m in rig:GetDescendants() do
    if m:IsA("Motor6D") and m.Part1 and Q[m.Part1.Name] then
      local c=m.C0; Q[m.Part1.Name]=c-c.Position
    end
  end
  src=process.args[4]
end
local J={Torso="root",Head="head",["Right Arm"]="ra",["Left Arm"]="la",["Right Leg"]="rl",["Left Leg"]="ll"}
local TREE={HumanoidRootPart={"Torso"}, Torso={"Head","Right Arm","Left Arm","Right Leg","Left Leg"}}
local function xf(part, v)
  local R=CFrame.fromEulerAnglesYXZ(math.rad(v[1]), math.rad(v[2]), math.rad(v[3]))
  local D=R
  if #v>=6 then D=CFrame.new(v[4],v[5],v[6])*R end
  local q=Q[part]; return q:Inverse()*D*q
end
local made=0
local only = process.args[5]
for name,a in baked do
  if only and not string.find(","..only..",", ","..name..",", 1, true) then continue end
  local ks=I.new("KeyframeSequence"); ks.Name="Sloth"..name; ks.Loop=a.loop
  ks.Priority=Enum.AnimationPriority[a.priority]
  local n=#a.frames
  for i,fr in a.frames do
    local kf=I.new("Keyframe"); kf.Time=(i-1)/a.fps
    if i==n then kf.Name="End" else kf.Name="Keyframe" end
    local function build(partName, parent)
      local p=I.new("Pose"); p.Name=partName
      local keyed = J[partName] ~= nil and (a.mask == nil or table.find(a.mask, J[partName]) ~= nil)
      if keyed then p.CFrame=xf(partName, fr[J[partName]]) else p.CFrame=CFrame.new() end
      p.Weight = if keyed then 1 else 0; -- v324: unkeyed joints (and the HRP placeholder) weight 0, like Studio's own exports p.EasingStyle=Enum.PoseEasingStyle.Linear; p.EasingDirection=Enum.PoseEasingDirection.In
      p.Parent=parent
      for _,c in (TREE[partName] or {}) do build(c, p) end
    end
    build("HumanoidRootPart", kf)
    kf.Parent=ks
  end
  fs.writeFile(outdir.."/Sloth"..name..".rbxm", roblox.serializeModel({ks}))
  made+=1
end
print("built", made, "using motors from", src)

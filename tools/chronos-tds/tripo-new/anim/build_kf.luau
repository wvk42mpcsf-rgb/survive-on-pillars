
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local serde=require("@lune/serde"); local process=require("@lune/process")
local I=roblox.Instance; local CFrame=roblox.CFrame; local Enum=roblox.Enum
local A=serde.decode("json", fs.readFile(process.args[1]))
local outdir=process.args[2]
local TREE={HumanoidRootPart={"Torso"}, Torso={"Head","Right Arm","Left Arm","Right Leg","Left Leg"}, ["Right Arm"]={"Staff"}}
local folder=I.new("Folder"); folder.Name="ChronosAnims_v2"
local names={}
for name,_ in A do table.insert(names,name) end
table.sort(names)
local n=0
for _,name in names do
  local a=A[name]
  local ks=I.new("KeyframeSequence"); ks.Name=name; ks.Loop=a.loop
  ks.Priority=Enum.AnimationPriority[a.priority]
  for _,fr in a.frames do
    local kf=I.new("Keyframe"); kf.Time=fr.t; kf.Parent=ks
    local function anyKeyed(x) if fr.poses[x] then return true end for _,cc in (TREE[x] or {}) do if anyKeyed(cc) then return true end end return false end
    local function build(pn, parent)
      local p=I.new("Pose"); p.Name=pn
      local d=fr.poses[pn]
      if d then p.CFrame=CFrame.new(d[1],d[2],d[3],d[4],d[5],d[6],d[7],d[8],d[9],d[10],d[11],d[12]); p.Weight=1
      else p.CFrame=CFrame.new(); p.Weight=0 end
      p.EasingStyle=Enum.PoseEasingStyle.Linear; p.EasingDirection=Enum.PoseEasingDirection.In
      p.Parent=parent
      for _,c in (TREE[pn] or {}) do if anyKeyed(c) then build(c,p) end end
    end
    build("HumanoidRootPart", kf)
  end
  fs.writeFile(outdir.."/"..name..".rbxm", roblox.serializeModel({ks}))
  ks:Clone().Parent=folder
  n+=1
end
fs.writeFile(outdir.."/ChronosAnims_v2.rbxmx", roblox.serializeModel({folder}, true))
-- read back check
local back=roblox.deserializeModel(fs.readFile(outdir.."/ChronosAnims_v2.rbxmx"))
local cnt=0; local kfs=0
for _,ks in back[1]:GetChildren() do cnt+=1; kfs+=#ks:GetChildren() end
print("BUILT",n,"readback sequences",cnt,"keyframes",kfs)

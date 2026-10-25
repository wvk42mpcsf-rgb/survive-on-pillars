
local RunService=game:GetService("RunService")
local p=Instance.new("Part"); p.Size=Vector3.new(2,2,2); p.CFrame=CFrame.new(0,3000,0); p.Parent=workspace
local y0=p.Position.Y; local t0=os.clock(); local n=0
while os.clock()-t0<2 do RunService.Heartbeat:Wait() n+=1 end
local r={dy=p.Position.Y-y0, beats=n, vel=p.AssemblyLinearVelocity.Y, run=RunService:IsRunning(), grav=workspace.Gravity, simrad=pcall(function() return p:GetNetworkOwner() end)}
p:Destroy()
return game:GetService("HttpService"):JSONEncode(r)

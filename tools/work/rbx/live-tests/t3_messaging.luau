
local MS=game:GetService("MessagingService")
local TOPIC="TabLiveTest_"..tostring(math.random(1e6))
local got={}
local t0=os.clock()
local conn=MS:SubscribeAsync(TOPIC, function(msg) table.insert(got,{data=msg.Data, recv=os.clock(), sent=msg.Sent, recvUnix=workspace:GetServerTimeNow()}) end)
print("subscribed to", TOPIC, string.format("in %.3fs", os.clock()-t0))
task.wait(1)
local sends={}
for i=1,5 do
  local s=os.clock()
  local ok,err=pcall(function() MS:PublishAsync(TOPIC, {i=i, t=s}) end)
  sends[i]=s
  print("publish", i, ok, ok and "" or err, string.format("call took %.3fs", os.clock()-s))
  task.wait(0.3)
end
task.wait(3)
print("received", #got, "of 5")
local tot=0
for _,g in ipairs(got) do
  local lat=g.recv-g.data.t
  tot+=lat
  print(string.format("  msg i=%d latency %.3fs (publish->callback, same server clock)", g.data.i, lat))
end
if #got>0 then print(string.format("avg latency %.3fs", tot/#got)) end
conn:Disconnect()
print("PASS", #got==5)

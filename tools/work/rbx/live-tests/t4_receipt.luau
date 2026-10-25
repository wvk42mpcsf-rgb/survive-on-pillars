
local RS=game:GetService("ReplicatedStorage")
local SSS=game:GetService("ServerScriptService")
local Players=game:GetService("Players")
local MSS=game:GetService("MessagingService")
local MarketplaceService=game:GetService("MarketplaceService")
local Config=require(RS.ShopConfig)
local GL=Config.GlobalLuck
local origKey, origTopic = GL.MemoryKey, GL.Topic
local map=game:GetService("MemoryStoreService"):GetSortedMap(GL.MemoryMap)
print("can read MarketplaceService.ProcessReceipt?", pcall(function() return MarketplaceService.ProcessReceipt end))
local function loadCopy(key, topic, name)
  GL.MemoryKey, GL.Topic = key, topic
  local c=SSS.GlobalLuckService:Clone(); c.Name=name; c.Parent=SSS
  local ok,S=pcall(require,c)
  GL.MemoryKey, GL.Topic = origKey, origTopic
  return S, c
end
-- the globalluck branch of LeaderboardManager's ProcessReceipt, verbatim logic, with the service injected
local ShopProducts=Config
local function processReceipt(receiptInfo, GLS, player)
  local entry = ShopProducts:getByProductId(receiptInfo.ProductId)
  if entry and entry.def.type == "globalluck" then
    local okGL, newEnd = pcall(function()
      return GLS.extend(receiptInfo.PurchaseId, entry.def.seconds or 3600, player)
    end)
    if not okGL or not newEnd then
      warn("[Shop] Global 2x Luck could not be extended: " .. tostring(newEnd))
      return Enum.ProductPurchaseDecision.NotProcessedYet, newEnd
    end
    return Enum.ProductPurchaseDecision.PurchaseGranted, newEnd
  end
  return "not a globalluck product"
end
local fake={PlayerId=681077373, ProductId=3717583297, PurchaseId="tabtest-"..DateTime.now().UnixTimestamp, CurrencySpent=0}
print("real first step: GetPlayerByUserId(681077373) =", Players:GetPlayerByUserId(681077373), "-> the real handler would return NotProcessedYet here (no player in a headless server)")
local S,c=loadCopy("GlobalLuckEnd_TEST","GlobalLuck_TEST","GL_TABTEST_R")
pcall(function() map:RemoveAsync("GlobalLuckEnd_TEST") end)
local t0=DateTime.now().UnixTimestamp
local d1,e1=processReceipt(fake,S,nil)
print("receipt", fake.PurchaseId, "->", tostring(d1), "newEnd-now", e1 and (e1-t0))
local d2,e2=processReceipt(fake,S,nil)
print("same receipt retried ->", tostring(d2), "newEnd unchanged:", e2==e1)
-- forced failure: a copy bound to an invalid MemoryStore key (over the 128-char limit) makes UpdateAsync throw
local F,cf=loadCopy(string.rep("X",200),"GlobalLuck_TEST","GL_TABTEST_F")
local fake2={PlayerId=681077373, ProductId=3717583297, PurchaseId="tabtest-fail-"..t0}
local d3,err3=processReceipt(fake2,F,nil)
print("forced store failure ->", tostring(d3), "error:", tostring(err3))
print("PASS granted", d1==Enum.ProductPurchaseDecision.PurchaseGranted and e1-t0>=3599, "PASS retry", d2==Enum.ProductPurchaseDecision.PurchaseGranted and e2==e1, "PASS failure", d3==Enum.ProductPurchaseDecision.NotProcessedYet)
-- cleanup
pcall(function() map:RemoveAsync("GlobalLuckEnd_TEST") end)
S.endsAt=0; S.refresh(); F.endsAt=0; F.refresh(); c:Destroy(); cf:Destroy()
print("TEST key after cleanup:", map:GetAsync("GlobalLuckEnd_TEST"), "REAL key:", map:GetAsync(origKey), "GlobalLuck2x:", workspace:GetAttribute("GlobalLuck2x"))


local fs=require("@lune/fs"); local luau=require("@lune/luau")
local P="/home/user/tab/work/rbx/patch_shop/"
local function loadmod(file, env) return luau.load(fs.readFile(P..file), {debugName=file, environment=env, injectGlobals=true})() end
-- ShopConfig
local cfg = loadmod("ShopConfig.lua", {})
local n=0 for k,p in cfg.Products do n+=1 assert(cfg:getByProductId(p.productId).key==k) end print("products",n)
local m=0 for k,g in cfg.GamePasses do if g.gamepassId>0 then m+=1 assert(cfg:getByGamePassId(g.gamepassId).key==k) end end print("passes with ids",m)
print("AutoRoll owned by", table.concat(cfg:ownedAttrs("AutoRoll"),","), "| Fast", table.concat(cfg:ownedAttrs("FastRollPass"),","), "| VIP", table.concat(cfg:ownedAttrs("VIPPass"),","))
for _,s in cfg.Catalog do for _,it in s.items do
  if it.kind=="pass" then assert(cfg.GamePasses[it.key], it.key) assert(cfg.Art[it.art], it.art) end
  if it.kind=="product" then assert(cfg.Products[it.key], it.key) assert(cfg.Art[it.art], it.art) end
end end print("catalog ok", #cfg.Catalog, "sections")
-- CodesServer with mocks
local function sig() local s={f={}} function s:Connect(fn) table.insert(self.f,fn) end function s:Fire(...) for _,fn in self.f do fn(...) end end return s end
local attrs={DataLoaded=true, RedeemedCodes=""}
local coins={Value=100}
local player={Name="P", GetAttribute=function(_,k) return attrs[k] end, SetAttribute=function(_,k,v) attrs[k]=v end}
local saves=0
local rf={Name="RedeemCode"}
local RS={FindFirstChild=function(_,n) if n=="RedeemCode" then return rf end end}
local SSS={WaitForChild=function(_,n) return n end, FindFirstChild=function(_,n) if n=="DataSaveNow" then return {Fire=function() saves+=1 end} end end}
local SS={WaitForChild=function(_,n) return n end}
local Players={PlayerRemoving=sig()}
local svc={Players=Players, ReplicatedStorage=RS, ServerScriptService=SSS, ServerStorage=SS}
local mods={AntiCheat={rateLimit=function() return true end}, ServerUtil={addCoins=function(_,p,a) coins.Value+=a return true end, addAttribute=function(_,p,k,a,d) attrs[k]=(attrs[k] or d)+a end}, ShopCodes=loadmod("ShopCodes.lua",{})}
local env={game={GetService=function(_,n) return svc[n] end}, require=function(x) return mods[x] end, Instance={new=function() error("no") end}}
loadmod("CodesServer.lua", env)
local function try(c) local r=rf.OnServerInvoke(player,c) print(string.format("%-12s -> ok=%s msg=%s | coins=%d", tostring(c), tostring(r.ok), r.msg, coins.Value)) end
try("release") try(" RELEASE ") try("NOPE") try("") try(5)
print("redeemed:", attrs.RedeemedCodes, "saves:", saves)

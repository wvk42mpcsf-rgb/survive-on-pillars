
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local P="/home/user/tab/work/rbx/patch_shop/"
local game=roblox.deserializePlace(fs.readFile(process.args[1]))
local RS=game:GetService("ReplicatedStorage"); local SSS=game:GetService("ServerScriptService"); local SS=game:GetService("ServerStorage"); local SG=game:GetService("StarterGui")
local function cmp(inst,file) if not inst then print("MISSING",file) return end print(inst.Source==fs.readFile(P..file) and "SAME" or "DIFF", inst:GetFullName(), #inst.Source) end
cmp(RS:FindFirstChild("ShopProducts"),"ShopProducts.lua")
cmp(SSS:FindFirstChild("KitHandler"),"KitHandler.lua")
cmp(SSS:FindFirstChild("DataManager"),"DataManager.lua")
cmp(SG.RollUI:FindFirstChild("Builder"),"RollUI.Builder.lua")
local shop=SG:FindFirstChild("ShopGui")
cmp(shop and shop:FindFirstChild("ShopController"),"ShopController.lua")
cmp(SSS:FindFirstChild("GlobalLuck"),"GlobalLuck.lua")
cmp(SSS:FindFirstChild("CodesServer"),"CodesServer.lua")
cmp(SS:FindFirstChild("ShopCodes"),"ShopCodes.lua")
if shop then for _,c in shop:GetChildren() do print("shopchild",c.Name,c.ClassName) end end

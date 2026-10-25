-- ShopController (Tab, Oct 2026): bootstrap only. Wiring lives in ReplicatedStorage.ShopService, ids/prices/catalog
-- in ReplicatedStorage.ShopConfig, and the look in a view ModuleScript next to this script (ShopConfig.View,
-- default "ShopView"). To restyle the shop, replace the view module; nothing else changes.
--
-- VIEW CONTRACT: the module returns { mount = function(gui: ScreenGui, Shop) } and inside mount it
--   * builds its frames under gui (this script clears any old static frames first),
--   * shows itself when gui.Enabled becomes true (HUD.Icons...OpenShop toggles Enabled) and ends its close with
--     gui.Enabled = false,
--   * keeps gui:SetAttribute("DP_CloseHook", true) + listens to the "DP_Close" attribute so controller B uses its
--     animated close (DeviceLayout),
--   * uses ReplicatedStorage.DeviceProfile for fit (see work/rbx/UI-DEVICE-NOTES.md "Shop"),
--   * buys only through Shop.buy / buyPass / buyProduct / buyWithCash, redeems through Shop.redeem, and reads
--     ownership / balances / global luck through Shop (signals: BalanceChanged, OwnershipChanged,
--     GlobalLuckChanged, PurchaseFinished, CashPurchaseResult).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 191
for _, c in ipairs(gui:GetChildren()) do
	if not c:IsA("LuaSourceContainer") then c:Destroy() end
end

local Shop = require(ReplicatedStorage:WaitForChild("ShopService"))
local viewName = Shop.Config.View or "ShopView"
local viewModule = gui:WaitForChild(viewName, 10)
if not viewModule then warn("[Shop] view module " .. viewName .. " is missing") return end
local ok, err = pcall(function() require(viewModule).mount(gui, Shop) end)
if not ok then warn("[Shop] view " .. viewName .. " failed: " .. tostring(err)) end

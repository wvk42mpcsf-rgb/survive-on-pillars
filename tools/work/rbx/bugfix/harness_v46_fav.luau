local M = require("./srvmock")
local roblox = require("@lune/roblox")
local src = [==[
-- v46 (Tab, Oct 10 2026): SetCore("PromptFavorite") / GetCore("IsFavorited") aren't real Roblox calls (no prompt ever showed,
-- and it always said "like the game first"). Use AvatarEditorService, on this place's own id (works on Test and the main game).
local AvatarEditorService = game:GetService("AvatarEditorService")
local function isFavorited()
	local ok, fav = pcall(function() return AvatarEditorService:GetFavorite(game.PlaceId, Enum.AvatarItemType.Asset) end)
	return ok and fav == true
end
local function promptFavorite()
	if isFavorited() then return true end
	local done, result = false, nil
	local conn = AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(r) done = true result = r end)
	local ok = pcall(function() AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true) end)
	if not ok then conn:Disconnect() return false end
	local t0 = os.clock()
	while not done and os.clock() - t0 < 30 do task.wait(0.1) end
	conn:Disconnect()
	task.wait(0.5)
	return isFavorited() or result == Enum.AvatarPromptResult.Success
end
return isFavorited, promptFavorite
]==]
local function case(fav0, result, favAfter)
	local game = M.world()
	local AES = game.AvatarEditorService
	local state = { fav = fav0, prompts = 0 }
	AES.PromptSetFavoriteCompleted = M.Signal()
	function AES:GetFavorite(id, t) assert(id == 124238640493920 and t == roblox.Enum.AvatarItemType.Asset) return state.fav end
	function AES:PromptSetFavorite(id, t, v) state.prompts += 1 M.task.delay(1, function() state.fav = favAfter AES.PromptSetFavoriteCompleted:Fire(result) end) end
	game.PlaceId = 124238640493920
	local out = {}
	M.run(game, "local a,b = (function() " .. src .. " end)() out.r = b()", nil, {}, { out = out })
	M.advance(3)
	return out.r, state.prompts
end
local r, n = case(true, nil, true); M.check(r == true and n == 0, "already favorited: true, no prompt")
r, n = case(false, roblox.Enum.AvatarPromptResult.Success, true); M.check(r == true and n == 1, "prompt -> favorited: true")
r, n = case(false, roblox.Enum.AvatarPromptResult.PermissionDenied, false); M.check(r == false and n == 1, "prompt declined: false")
print("fails", M.fails, "errors", #M.errors)

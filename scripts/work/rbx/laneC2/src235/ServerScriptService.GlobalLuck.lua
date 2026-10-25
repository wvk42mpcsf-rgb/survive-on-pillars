-- GlobalLuck (Tab, Oct 2026; v13): starts ServerScriptService.GlobalLuckService, which owns the world-wide
-- Global 2x Luck timer (developer product, +1 hour per buy, shared by every server via MemoryStore + MessagingService)
-- and sets workspace.GlobalLuck2x / GlobalLuckEndsAt + ReplicatedStorage.GlobalLuckEndsAt. See that module.
local SSS = game:GetService("ServerScriptService")
require(SSS:WaitForChild("GlobalLuckService")).start()

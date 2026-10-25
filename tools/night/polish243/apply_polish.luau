-- apply_polish.luau <place.rbxl> <srcdir> <N> : SOP Test polish (lighting form-shading + BotAI human/less pushy + ImpactFX +
-- sea glints). Lane A only (the .rbxl writer). Originals -> ServerStorage.SOPv<N>_Removed. Run from this directory.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local P = require("./polish_apply")
local PATH, D, N = process.args[1], process.args[2], tonumber(process.args[3])
assert(PATH and D and N, "usage: apply_polish.luau <place.rbxl> <srcdir> <N>")
local game = roblox.deserializePlace(fs.readFile(PATH))
P.apply(game, D, N)
fs.writeFile(PATH, roblox.serializePlace(game))
print("APPLIED polish as v" .. N)

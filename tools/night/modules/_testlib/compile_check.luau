local fs = require("@lune/fs") local luau = require("@lune/luau") local process = require("@lune/process")
local bad = 0
for _, f in ipairs(process.args) do
	local ok, e = pcall(luau.compile, fs.readFile(f))
	print(ok and "OK " or "ERR", f, ok and "" or tostring(e)) if not ok then bad += 1 end
end
if bad > 0 then process.exit(1) end
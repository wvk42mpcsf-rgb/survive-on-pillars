local fs=require("@lune/fs"); local luau=require("@lune/luau"); local process=require("@lune/process")
local dir=process.args[1]
local bad=0
for _,f in fs.readDir(dir) do
  if f:match("%.lua$") then
  local ok,err=pcall(luau.compile, fs.readFile(dir.."/"..f))
  if not ok then bad+=1 print("FAIL",f,err) else print("ok",f) end end
end
print("bad",bad)

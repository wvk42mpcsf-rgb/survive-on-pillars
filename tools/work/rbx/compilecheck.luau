
local fs=require("@lune/fs"); local luau=require("@lune/luau")
local bad=0
for _,f in fs.readDir("/home/user/tab/work/rbx/patch") do
  local src=fs.readFile("/home/user/tab/work/rbx/patch/"..f)
  local ok,err=pcall(luau.compile, src)
  if not ok then bad+=1 print("FAIL",f,err) else print("ok",f) end
end
print("bad",bad)

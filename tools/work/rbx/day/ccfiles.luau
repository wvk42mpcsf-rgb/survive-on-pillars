local fs=require("@lune/fs"); local luau=require("@lune/luau"); local process=require("@lune/process")
for i=1,#process.args do local ok,err=pcall(luau.compile,fs.readFile(process.args[i])) print(ok and "OK" or "FAIL", process.args[i], ok and "" or tostring(err)) end

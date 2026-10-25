local SS=game:GetService("ServerStorage"); local r={}
for _,f in SS:GetChildren() do if f.Name:match("^SOPv26[78]_Removed$") then local ro=f:FindFirstChild("RevampOriginals"); r[f.Name]={n=#f:GetChildren(), ro=ro and #ro:GetChildren() or -1} end end
return game:GetService("HttpService"):JSONEncode(r)

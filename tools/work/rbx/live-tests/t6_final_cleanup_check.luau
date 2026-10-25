
local map=game:GetService("MemoryStoreService"):GetSortedMap("GlobalLuck")
local items=map:GetRangeAsync(Enum.SortDirection.Ascending, 100)
print("GlobalLuck map entries:", #items)
for _,it in ipairs(items) do print("  ", it.key) end
print("REAL GlobalLuckEnd:", map:GetAsync("GlobalLuckEnd"))

-- BotNames (Tab, v63, Oct 10 2026): human-looking Roblox usernames + display names for bots. Many different styles
-- mixed together (plain names with numbers, mashed words, keyboard gibberish, aesthetic lowercase, "TheReal...",
-- Roblox-suggestion style, first+last, alt accounts...), random lengths/casing/numbers. Follows Roblox username rules
-- (3–20 letters/digits, at most one underscore, not at the ends). Generated, never copied from a real account.
-- Unique within the server.
local Players = game:GetService("Players")
local BotNames = {}
local rng = Random.new()
local function pick(t) return t[rng:NextInteger(1, #t)] end
local function chance(p) return rng:NextNumber() < p end

local FIRST = { "tyler","maya","ethan","sophia","liam","ava","noah","emma","jayden","olivia","mason","chloe","logan","lily",
	"aiden","zoe","lucas","mia","caleb","ella","owen","harper","elijah","aria","carter","layla","wyatt","nora","jackson",
	"riley","gavin","kayla","brody","sadie","colton","bella","hunter","ruby","landon","jade","max","nina","kai","luna",
	"jake","abby","ryan","emily","dylan","grace","tristan","leah","eli","ivy","jace","maddie","finn","kenzie","cole",
	"brooke","zane","piper","declan","alyssa","miles","hailey","nate","jordyn","isaac","skye","adrian","daisy","ben",
	"tessa","sam","lexi","jonah","camila","diego","sofia","mateo","valeria","andre","jasmine","malik","aaliyah","trey",
	"nevaeh","jamal","imani","omar","amira","raj","priya","ahmed","yasmin","minh","linh","khoa","an","bao","jin","yuna",
	"hiro","sakura","leo","marco","gio","ana","luis","carlos","dani","zay","mikey","bryce","drew","alex","charlie",
	"quinn","reese","jesse","rowan","blake","parker","peyton","sky","josie","cash","axel","ezra","ronan","milo","theo" }
local LAST = { "smith","johnson","williams","brown","jones","garcia","miller","davis","martinez","lopez","wilson","anderson",
	"thomas","taylor","moore","martin","lee","thompson","white","harris","clark","lewis","young","walker","hall","allen",
	"king","wright","scott","green","baker","adams","nelson","hill","campbell","mitchell","carter","roberts","nguyen",
	"tran","pham","kim","park","patel","khan","rivera","cruz","reyes","ortiz","gomez","diaz","brooks","hayes","ross" }
local ADJ = { "cool","fast","happy","silly","sneaky","quiet","fluffy","crispy","spicy","sleepy","lucky","tiny","giant","angry",
	"chill","frozen","golden","rusty","shiny","salty","sour","sweet","wild","lazy","brave","crazy","dizzy","fuzzy","jumpy",
	"mighty","noisy","rapid","soggy","speedy","sunny","toasty","wavy","zesty","epic","purple","blue","red","green","pink",
	"orange","dark","bright","funky","goofy","grumpy","jolly","kind","loud","odd","proud","royal","smooth","sticky","super" }
local NOUN = { "pizza","taco","potato","chip","noodle","muffin","pickle","nugget","waffle","donut","cookie","pancake","burger",
	"apple","banana","mango","cherry","lemon","melon","bean","toast","cheese","bagel","pretzel","sushi","ramen","fries",
	"panda","tiger","fox","wolf","bear","duck","goose","frog","otter","koala","sloth","shark","whale","dolphin","bunny",
	"kitten","puppy","hamster","turtle","dragon","unicorn","dino","penguin","llama","raccoon","moose","owl","parrot",
	"rocket","comet","planet","star","cloud","storm","thunder","river","ocean","forest","mountain","pebble","rock",
	"ninja","pirate","knight","wizard","robot","alien","ghost","zombie","bandit","gamer","builder","runner","jumper" }
local AESTH = { "vanilla","peach","cherry","honey","luna","star","angel","bloom","daisy","berry","mochi","boba","cloud",
	"velvet","pixie","fairy","kitty","bunny","sugar","candy","coco","rose","lily","dream","moon","sky","snow","pearl" }
local GAMES = { "bloxburg","adoptme","brookhaven","jailbreak","bedwars","arsenal","tower","obby","doors","bladeball",
	"petsim","murder","royale","piggy","natural","flee","work","skywars","mm2","bloxfruits" }
local GAME_TAIL = { "fan","lover","pro","player","kid","girl","boy","god","noob","master","addict","queen","king" }
local KEYS = { "qwerty","asdf","zxcv","hjkl","qwe","asd","jkl","uiop","fghj","poiu","lkjh","mnbv" }
local CONS = "bcdfghjklmnpqrstvwxz"
local VOW = "aeiouy"

local function cap(s) return s:sub(1, 1):upper() .. s:sub(2) end
local function casing(s)
	local r = rng:NextNumber()
	if r < 0.45 then return s:lower() elseif r < 0.85 then return cap(s) else return s:upper() end
end
local function year() return tostring(rng:NextInteger(2007, 2016)) end
local function digits(n) local t = {} for i = 1, n do t[i] = tostring(rng:NextInteger(0, 9)) end return table.concat(t) end
local function num()
	local r = rng:NextNumber()
	if r < 0.25 then return year()
	elseif r < 0.45 then return year():sub(3)
	elseif r < 0.7 then return digits(rng:NextInteger(1, 2))
	elseif r < 0.9 then return digits(rng:NextInteger(3, 4))
	else return string.rep(tostring(rng:NextInteger(1, 9)), rng:NextInteger(2, 4)) end
end
local function gib(len)
	local t = {}
	for i = 1, len do
		local pool = (i % 2 == 0 and chance(0.6)) and VOW or CONS
		local k = rng:NextInteger(1, #pool)
		t[i] = pool:sub(k, k)
	end
	return table.concat(t)
end
local function sep() return chance(0.3) and "_" or "" end

local STYLES = {
	{ 14, function() return casing(pick(FIRST)) .. sep() .. num() end },                               -- tyler2009, Maya_27
	{ 12, function() return cap(pick(ADJ)) .. cap(pick(NOUN)) .. digits(rng:NextInteger(2, 4)) end },   -- CoolPizza2847
	{ 10, function() return casing(pick(NOUN)) .. sep() .. casing(pick(NOUN)) .. (chance(0.6) and num() or "") end }, -- PotatoChip_771
	{ 8, function() return gib(rng:NextInteger(4, 7)) .. (chance(0.5) and digits(rng:NextInteger(1, 4)) or "") end }, -- xkqzlr
	{ 6, function() local l = string.rep(string.char(rng:NextInteger(97, 122)), rng:NextInteger(3, 5)) return l .. digits(rng:NextInteger(2, 4)) end }, -- jjjj1234
	{ 7, function() local a = pick(AESTH) local last = a:sub(-1) return (chance(0.5) and a:gsub("a", "x", 1) or a) .. string.rep(last, rng:NextInteger(1, 2)) .. (chance(0.4) and pick({ "y", "ie", "z", "s" }) or "") end }, -- vxnillaa
	{ 6, function() return pick({ "TheReal", "ItsJust", "its", "Not", "Real", "iam", "Its" }) .. cap(pick(FIRST)) .. (chance(0.4) and pick({ "_YT", "TV", "_RBLX", "" }) or "") end }, -- TheRealDanny_YT
	{ 8, function() local f, l = pick(FIRST), pick(LAST) return (chance(0.5) and cap(f) .. sep() .. cap(l) or f .. l) .. (chance(0.5) and num() or "") end }, -- Liam_Carter08
	{ 5, function() return pick(GAMES) .. pick(GAME_TAIL) .. (chance(0.7) and num() or "") end },         -- bloxburglover33
	{ 5, function() return pick(KEYS) .. digits(rng:NextInteger(2, 5)) end },                            -- asdf9921
	{ 4, function() return casing(pick(FIRST)) .. pick({ "salt", "alt", "Alt", "_alt", "2", "backup" }) .. (chance(0.4) and tostring(rng:NextInteger(2, 4)) or "") end }, -- noahsalt2
	{ 5, function() return casing(pick(FIRST)) .. pick({ "x", "z", "o", "" }) .. gib(rng:NextInteger(1, 3)) .. (chance(0.5) and num() or "") end }, -- kaiz_7 style
	{ 4, function() return cap(pick(ADJ)) .. cap(pick(FIRST)) .. (chance(0.6) and num() or "") end },     -- SneakyLiam44
	{ 3, function() return pick({ "lil", "big", "mr", "ms", "sir", "only" }) .. sep() .. casing(pick(NOUN)) .. (chance(0.5) and num() or "") end },
}
local TOTAL = 0
for _, s in ipairs(STYLES) do TOTAL += s[1] end

-- Roblox username rules: 3-20 chars, [A-Za-z0-9_], max one underscore, no underscore at either end
function BotNames.valid(n)
	if #n < 3 or #n > 20 then return false end
	if n:find("[^%w_]") then return false end
	local _, u = n:gsub("_", "")
	if u > 1 then return false end
	if n:sub(1, 1) == "_" or n:sub(-1) == "_" then return false end
	return true
end

local used = {}
function BotNames.reset() table.clear(used) end

local function raw()
	local r = rng:NextNumber() * TOTAL
	for _, s in ipairs(STYLES) do
		r -= s[1]
		if r <= 0 then return s[2]() end
	end
	return STYLES[1][2]()
end

local function displayFor(user)
	local r = rng:NextNumber()
	if r < 0.55 then return user end
	if r < 0.85 then local f = pick(FIRST) return chance(0.5) and f or cap(f) end
	if r < 0.93 then return cap(pick(FIRST)) .. cap(pick(LAST):sub(1, 1)) end
	return pick(AESTH) .. string.rep(pick({ "a", "e", "y" }), rng:NextInteger(1, 2))
end

-- returns username, displayName (unique in this server, never the name of a player in it)
function BotNames.next()
	for _ = 1, 200 do
		local n = raw()
		if #n > 20 then n = n:sub(1, 20) end
		n = n:gsub("_+$", "")
		local key = n:lower()
		if BotNames.valid(n) and not used[key] and not Players:FindFirstChild(n) then
			used[key] = true
			return n, displayFor(n)
		end
	end
	local n = "player" .. digits(6)
	used[n] = true
	return n, n
end

return BotNames

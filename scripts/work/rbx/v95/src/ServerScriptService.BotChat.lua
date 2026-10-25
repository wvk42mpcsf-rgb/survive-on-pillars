-- BotChat (Tab, v64, Oct 10 2026): bots type like real kids — rarely, short, lowercase, sometimes typos — and their
-- messages look like players' (chat window line with a coloured name + a bubble over the head, via TextChatService on
-- each client, StarterPlayerScripts.BotChatClient). Only lines from the fixed lists below (nothing generated live).
-- Limits: a bot speaks at most once every 25–60 s, and no more than 2 bot lines in any 8 s.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local BotChat = {}
local rng = Random.new()
local function rand(a, b) return a + rng:NextNumber() * (b - a) end
local function chance(p) return rng:NextNumber() < p end

local remote = RS:FindFirstChild("BotChatMessage")
if not remote then remote = Instance.new("RemoteEvent") remote.Name = "BotChatMessage" remote.Parent = RS end

BotChat.LINES = {
	start = { "gl", "gl everyone", "lets go", "lets gooo", "ok", "here we go", "gl hf", "hi", "yo", "this map again lol",
		"pls dont target me", "im winning this one", "ready", "ok lets go", "glgl", "ight", "hii" },
	hit = { "bruh", "WHY", "hey", "stop", "bro", "ow", "rude", "who did that", "again??", "noo", "pls", "bro stop",
		"bruhh", "wow ok", "hey!!", "why me", "ok who", "dude" },
	knock = { "lol", "ez", "oops", "sorry lol", "byee", "lol bye", "gotcha", "hehe", "lol sorry", "oop", "got em" },
	fall = { "noooo", "lag", "LAG", "bruh", "nooo why", "i lagged", "rip", "rip me", "not fair", "how", "noo",
		"bruh moment", "i was lagging", "ugh", "nooooo", "whyy" },
	win = { "gg", "ggs", "gg wp", "lets goo", "yesss", "gg everyone", "gg ez", "LETS GO", "yay", "ggg", "gg!!" },
	otherwin = { "gg", "ggs", "gg wp", "gg", "nice", "ggs that was close", "gg lol", "gg next round", "gg", "wp" },
	idle = { "this game is fun", "anyone else lagging", "my wifi is so bad", "lol", "what items do u guys have",
		"i keep getting freeze gun", "bomb launcher is op", "black hole is so op", "how do u use the grapple", "brb",
		"im bored", "who is winning", "water rising soon", "i need a shield", "this is fun", "lol this game", "hmm",
		"why do i never get black hole", "i almost fell lol", "ok im scared of the edge" },
}
-- chance that a bot says something when the thing happens (most of the time they don't)
BotChat.CHANCE = { start = 0.18, hit = 0.12, knock = 0.3, fall = 0.35, win = 0.75, otherwin = 0.3, idle = 0.25 }

local roster = {}      -- [model] = { user, display, nextOk }
local recent = {}      -- times of recent bot lines (global limit)
BotChat.MIN_GAP, BotChat.MAX_GAP = 25, 60
BotChat.WINDOW, BotChat.WINDOW_MAX = 8, 2

function BotChat.register(model)
	roster[model] = {
		user = model:GetAttribute("BotName") or model.Name,
		display = model:GetAttribute("BotDisplayName") or model:GetAttribute("BotName") or model.Name,
		nextOk = os.clock() + rand(3, 10),
	}
end

-- small human mistakes now and then: a doubled or missing letter
function BotChat.typo(s)
	if #s < 4 or rng:NextNumber() > 0.12 then return s end
	local i = rng:NextInteger(2, #s - 1)
	if s:sub(i, i) == " " then return s end
	if chance(0.5) then return s:sub(1, i) .. s:sub(i, i) .. s:sub(i + 1) end
	return s:sub(1, i - 1) .. s:sub(i + 1)
end

local function globalOk(now)
	local n = 0
	for i = #recent, 1, -1 do
		if now - recent[i] < BotChat.WINDOW then n += 1 else table.remove(recent, i) end
	end
	return n < BotChat.WINDOW_MAX
end

-- returns the line it will send (after a typing delay) or nil
function BotChat.event(model, kind, force)
	local r = roster[model]
	if not r then return nil end
	local now = os.clock()
	if now < r.nextOk then return nil end
	if not force and not chance(BotChat.CHANCE[kind] or 0) then return nil end
	if not globalOk(now) then return nil end
	local list = BotChat.LINES[kind]
	if not list then return nil end
	local text = BotChat.typo(list[rng:NextInteger(1, #list)])
	r.nextOk = now + rand(BotChat.MIN_GAP, BotChat.MAX_GAP)
	table.insert(recent, now)
	local delay = rand(0.6, 1.8) + #text * rand(0.05, 0.12) -- reading + typing time
	task.delay(delay, function()
		pcall(function() -- v68
			local head = model.Parent and model:FindFirstChild("Head") or nil
			remote:FireAllClients(head, r.user, r.display, text)
		end)
	end)
	return text
end

-- round over: the winning bot may say gg; a couple of others may too (even ones already out, like real players)
local hook = SSS:FindFirstChild("BotChatEvent")
if not hook then hook = Instance.new("BindableEvent") hook.Name = "BotChatEvent" hook.Parent = SSS end
hook.Event:Connect(function(what, winnerModel)
	if what ~= "RoundOver" then return end
	if winnerModel and roster[winnerModel] then BotChat.event(winnerModel, "win") end
	local others = {}
	for m in pairs(roster) do if m ~= winnerModel then table.insert(others, m) end end
	for _ = 1, 2 do
		if #others == 0 then break end
		local m = table.remove(others, rng:NextInteger(1, #others))
		task.delay(rand(1, 4), function() BotChat.event(m, "otherwin") end)
	end
	task.delay(12, function() -- forget this round's bots once the next one is being set up
		for m in pairs(roster) do if not m.Parent then roster[m] = nil end end
	end)
end)

return BotChat

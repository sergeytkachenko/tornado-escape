-- Admin: команди тільки для адмінів зі списку. Писати в чат: /admin, /fly, /speed 500, /cups 10, /level 3,
-- /tp finish, /tp start, /tp lobby, /jump 120. Те саме працює з крапкою з комою: ;speed 500
-- Для іншого гравця в кінці додай його ім'я або all: /speed 500 Petro, /fly Petro, /cups 10 all
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local notifyEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify")
local levelValue = ReplicatedStorage:WaitForChild("Level")

-- Адмін тільки той, чий UserId є в цьому списку. Можна дописати ще: { 123456, 789012 }
local EXTRA_ADMINS = { 9224384879, 5359084825 } -- 3000556 (gojo), roblox_user_5359084825 (murrqaa)

local GOLD = Color3.fromRGB(255, 215, 60)
local RED = Color3.fromRGB(255, 110, 110)
local FINISH_Z = Config.START_Z + Config.TRACK_LENGTH

local function isAdmin(p)
	return table.find(EXTRA_ADMINS, p.UserId) ~= nil
end

local function tell(p, text, color)
	notifyEvent:FireClient(p, text, color or GOLD)
end

local function stat(p, name)
	local leaderstats = p:FindFirstChild("leaderstats")
	return leaderstats and leaderstats:FindFirstChild(name)
end

local function getHumanoid(p)
	local char = p.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

-- Команди для гравця: handler(target, args) повертає текст або nil і текст помилки.
-- Число в TARGETED каже, скільки слів у команди перед іменем гравця.
local commands = {}
local TARGETED = { fly = 0, speed = 1, cups = 1, jump = 1, tp = 1 }
local PLACES = { finish = true, start = true, lobby = true }
local ALL_WORDS = { all = true, ["всі"] = true, ["Всі"] = true, ["ВСІ"] = true, ["все"] = true, ["Все"] = true }
local OTHER_WORDS = { others = true, ["інші"] = true, ["Інші"] = true }
local ME_WORDS = { me = true, ["я"] = true, ["Я"] = true }

commands.admin = function(p)
	tell(p, "👑 /fly · /speed 500 · /cups 10 · /jump 120 · /tp finish | start | lobby · /level 3")
	task.delay(2.6, function()
		tell(p, "For another player add a name or all: /speed 500 Petro · /fly Petro · /cups 10 all")
	end)
	task.delay(5.2, function()
		tell(p, "Races: /event lightning | wind | debris | twister | fog | golden · /theme desert | winter | city")
	end)
end

-- Політ: сервер лише вмикає прапорець, літає гравець у клієнтському скрипті Fly
commands.fly = function(target)
	local on = not target:GetAttribute("AdminFly")
	target:SetAttribute("AdminFly", on)
	return on and "🕊️ Flying on: WASD, Space up, Ctrl down" or "Flying off"
end

commands.speed = function(target, args)
	local n = tonumber(args[1])
	local speed = stat(target, "Speed")
	if not n or not speed then
		return nil, "Type it like this: /speed 500 or /speed 500 name"
	end
	speed.Value = math.clamp(math.floor(n), 0, 1000000000)
	return "⚡ Speed: " .. speed.Value
end

commands.cups = function(target, args)
	local n = tonumber(args[1])
	local cups = stat(target, "Cups")
	if not n or not cups then
		return nil, "Type it like this: /cups 10 or /cups 10 name"
	end
	n = math.clamp(math.floor(n), 0, 1000000)
	cups.Value += n
	local total = target:FindFirstChild("TotalCups")
	if total then
		total.Value += n
	end
	return "🏆 +" .. n .. " cups"
end

commands.level = function(p, args)
	local n = tonumber(args[1])
	if not n then
		tell(p, "Type it like this: /level 3", RED)
		return
	end
	levelValue.Value = math.clamp(math.floor(n), 1, 100)
	tell(p, "🌪️ Tornado level: " .. levelValue.Value)
end

commands.jump = function(target, args)
	local n = tonumber(args[1])
	local hum = getHumanoid(target)
	if not n or not hum then
		return nil, "Type it like this: /jump 120 or /jump 120 name"
	end
	hum.UseJumpPower = true
	hum.JumpPower = math.clamp(n, 0, 500)
	return "🦘 Jump power: " .. hum.JumpPower
end

commands.tp = function(target, args)
	local where = string.lower(args[1] or "")
	local pos
	if where == "finish" then
		pos = Vector3.new(0, 5, FINISH_Z + 10)
	elseif where == "start" then
		pos = Vector3.new(0, 5, Config.START_Z + 8)
	elseif where == "lobby" then
		pos = Vector3.new(0, 5, 0)
	end
	local char = target.Character
	if not pos or not char then
		return nil, "Type it like this: /tp finish, /tp start or /tp lobby (a name works too)"
	end
	char:PivotTo(CFrame.new(pos))
	return "✨ Teleport: " .. where
end

-- Подія й тема наступних забігів (поки адмін не поверне «випадково»)
local EVENT_WORDS = {
	lightning = "lightning", ["гроза"] = "lightning",
	wind = "wind", ["вітер"] = "wind",
	debris = "debris", ["каміння"] = "debris",
	twister = "twister", ["смерч"] = "twister",
	fog = "fog", ["туман"] = "fog",
	golden = "golden", ["золото"] = "golden",
	none = "none", ["нічого"] = "none",
	random = "", ["випадково"] = "",
}
local THEME_WORDS = {
	meadow = "meadow", ["луг"] = "meadow",
	desert = "desert", ["пустеля"] = "desert",
	winter = "winter", ["зима"] = "winter",
	city = "city", ["місто"] = "city",
	random = "", ["випадково"] = "",
}

commands.event = function(p, args)
	local pick = EVENT_WORDS[args[1] or ""]
	if pick == nil then
		tell(p, "Type it like this: /event lightning | wind | debris | twister | fog | golden | none | random", RED)
		return
	end
	ReplicatedStorage:SetAttribute("ForceEvent", if pick ~= "" then pick else nil)
	tell(p, if pick ~= "" then "Event for the next races: " .. args[1] else "Events are random again")
end

commands.theme = function(p, args)
	local pick = THEME_WORDS[args[1] or ""]
	if pick == nil then
		tell(p, "Type it like this: /theme meadow | desert | winter | city | random", RED)
		return
	end
	ReplicatedStorage:SetAttribute("ForceTheme", if pick ~= "" then pick else nil)
	tell(p, if pick ~= "" then "Track for the next races: " .. args[1] else "The track is random again")
end

-- Кого стосується команда: без імені - самого адміна, all - усіх, інакше шукає за початком імені
local function findTargets(p, word)
	if not word or word == "" or ME_WORDS[word] then
		return { p }
	end
	if ALL_WORDS[word] then
		return Players:GetPlayers()
	end
	if OTHER_WORDS[word] then
		local list = {}
		for _, other in Players:GetPlayers() do
			if other ~= p then
				table.insert(list, other)
			end
		end
		if #list == 0 then
			return nil, "Nobody is here except you"
		end
		return list
	end
	local w = string.lower(word)
	if string.sub(w, 1, 1) == "@" then
		w = string.sub(w, 2)
	end
	local exact, prefix = {}, {}
	for _, other in Players:GetPlayers() do
		local name, display = string.lower(other.Name), string.lower(other.DisplayName)
		if name == w or display == w then
			table.insert(exact, other)
		elseif string.sub(name, 1, #w) == w or string.sub(display, 1, #w) == w then
			table.insert(prefix, other)
		end
	end
	local found = if #exact > 0 then exact else prefix
	if #found == 0 then
		return nil, ("No player called %s here"):format(word)
	end
	if #found > 1 then
		local names = {}
		for _, other in found do
			table.insert(names, other.Name)
		end
		return nil, "Found several: " .. table.concat(names, ", ") .. ". Type the name more exactly"
	end
	return found
end

-- /speed Petro 500 теж спрацює: якщо перше слово не підходить, а друге підходить, міняє їх місцями
local function fixOrder(name, args)
	local function fits(word)
		if name == "tp" then
			return word ~= nil and PLACES[string.lower(word)] == true
		end
		return tonumber(word) ~= nil
	end
	if TARGETED[name] == 1 and not fits(args[1]) and fits(args[2]) then
		args[1], args[2] = args[2], args[1]
	end
end

local function run(p, name, args)
	local handler = commands[name]
	if not handler then
		return
	end
	if not isAdmin(p) then
		tell(p, "This command is only for admins", RED)
		return
	end
	local own = TARGETED[name]
	if own == nil then
		handler(p, args)
		return
	end
	fixOrder(name, args)
	local targets, problem = findTargets(p, args[own + 1])
	if not targets then
		tell(p, problem, RED)
		return
	end
	local done, lastText = 0, nil
	for _, target in targets do
		local text, bad = handler(target, args)
		if text then
			done += 1
			lastText = text
			tell(target, text)
		elseif #targets == 1 then
			tell(p, bad, RED)
			return
		end
	end
	if #targets > 1 then
		tell(p, "✅ Players: " .. done .. " · " .. (lastText or "nothing changed"))
	elseif targets[1] ~= p then
		tell(p, "✅ " .. targets[1].DisplayName .. ": " .. lastText)
	end
end

local function splitWords(text)
	local words = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(words, word)
	end
	return words
end

-- Команди з косою рискою: /speed 500
for name in commands do
	local command = Instance.new("TextChatCommand")
	command.Name = "Admin_" .. name
	command.PrimaryAlias = "/" .. name
	command.Triggered:Connect(function(textSource, message)
		local p = Players:GetPlayerByUserId(textSource.UserId)
		if p then
			local words = splitWords(message)
			table.remove(words, 1)
			run(p, name, words)
		end
	end)
	command.Parent = TextChatService
end

-- Позначка над головою адміна
local function addTag(char)
	local head = char:WaitForChild("Head", 5)
	if not head or head:FindFirstChild("AdminTag") then
		return
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "AdminTag"
	tag.Size = UDim2.fromScale(5, 1.1)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 150
	tag.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = GOLD
	label.TextStrokeTransparency = 0
	label.Text = "👑 ADMIN"
	label.Parent = tag
	tag.Parent = head
end

local function onPlayer(p)
	print("[Admin]", p.Name, "UserId", p.UserId, "game owner", game.CreatorId, "admin:", isAdmin(p))
	-- Те саме з крапкою з комою: ;speed 500
	p.Chatted:Connect(function(message)
		if string.sub(message, 1, 1) == ";" then
			local words = splitWords(string.sub(message, 2))
			local name = string.lower(table.remove(words, 1) or "")
			run(p, name, words)
		end
	end)
	if isAdmin(p) then
		p.CharacterAdded:Connect(addTag)
		if p.Character then
			task.spawn(addTag, p.Character)
		end
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end

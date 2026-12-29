-- SelfTestClient (ТИМЧАСОВИЙ, лише в тестовій збірці): проганяє всі можливості гри й друкує підсумок у Output
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")

local Config = require(RS:WaitForChild("Config"))
local player = Players.LocalPlayer
local remotes = RS:WaitForChild("Remotes")
local shop = remotes:WaitForChild("Shop")
local cmd = RS:WaitForChild("TestCmd")
local status = RS:WaitForChild("Status")
local roundInfo = RS:WaitForChild("RoundInfo")
local level = RS:WaitForChild("Level")
local FINISH_Z = Config.START_Z + Config.TRACK_LENGTH

local function intermissionLeft()
	return if status:GetAttribute("Phase") == "intermission" then status:GetAttribute("Seconds") else nil
end

local pass, fail, failed = 0, 0, {}
local function check(name, cond, detail)
	if cond then
		pass += 1
	else
		fail += 1
		table.insert(failed, name)
	end
	local text = string.gsub(tostring(detail), "\n", " / ")
	print(("[T] %s %s | %s"):format(if cond then "ok" else "FAIL", name, text))
end

local function near(a, b, tol)
	return type(a) == "number" and math.abs(a - b) <= (tol or 0.01) * math.max(1, math.abs(b))
end

local function waitFor(fn, timeout)
	local t0 = os.clock()
	while os.clock() - t0 < timeout do
		if fn() then
			return true
		end
		task.wait(0.1)
	end
	return false
end

-- Спостерігачі
local notes = {}
remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text)
	table.insert(notes, tostring(text))
end)
local function countNotes(pattern, from)
	local n = 0
	for i = from or 1, #notes do
		if string.find(notes[i], pattern, 1, true) then
			n += 1
		end
	end
	return n
end
local function sawNote(pattern, from)
	for i = from or 1, #notes do
		if string.find(notes[i], pattern, 1, true) then
			return true
		end
	end
	return false
end

local gusts, flungs, starts = 0, 0, 0
local sfx = {}
remotes:WaitForChild("Gust").OnClientEvent:Connect(function()
	gusts += 1
end)
remotes:WaitForChild("Flung").OnClientEvent:Connect(function()
	flungs += 1
end)
remotes:WaitForChild("RoundStart").OnClientEvent:Connect(function()
	starts += 1
end)
remotes:WaitForChild("Sfx").OnClientEvent:Connect(function(name)
	sfx[name] = (sfx[name] or 0) + 1
end)

local spawned = {}
local WATCH = {
	StrikeMark = true,
	Bolt = true,
	FallingRock = true,
	MiniTwister = true,
	BoostPad = true,
	ShieldPickup = true,
	CupPickup = true,
	BotRunner = true,
}
workspace.DescendantAdded:Connect(function(inst)
	if WATCH[inst.Name] then
		spawned[inst.Name] = (spawned[inst.Name] or 0) + 1
	end
end)

local function getChar()
	return player.Character or player.CharacterAdded:Wait()
end
local function getRoot()
	return getChar():WaitForChild("HumanoidRootPart")
end
local function tp(x, y, z)
	local root = getRoot()
	root.AssemblyLinearVelocity = Vector3.zero
	getChar():PivotTo(CFrame.new(x, y, z))
end

local adminHook = RS:WaitForChild("TestAdmin")
local function say(text)
	-- У Studio чат може бути вимкнений, тому команду виконує тестовий гачок в Admin (той самий run)
	if string.sub(text, 1, 1) == "/" or string.sub(text, 1, 1) == ";" then
		text = string.sub(text, 2)
	end
	adminHook:FireServer(text)
	task.wait(0.8)
	return true
end

local function main()
	local leaderstats = player:WaitForChild("leaderstats", 40)
	check("leaderstats", leaderstats ~= nil, "")
	local speed = leaderstats:WaitForChild("Speed")
	local cups = leaderstats:WaitForChild("Cups")
	local function buy(action, id)
		return shop:InvokeServer(action, id or "")
	end

	getRoot()
	------------------------------------------------------------------
	-- 0. Підказка новачку: крок 1 (стрілка до доріжки), потім крок 2 на доріжці
	------------------------------------------------------------------
	local hudGui = player:WaitForChild("PlayerGui"):WaitForChild("TornadoHUD", 20)
	local card = hudGui and hudGui:WaitForChild("Tutorial", 10)
	local cardText = card and card:FindFirstChild("Text")
	local function tutorialStep()
		return player:GetAttribute("TutorialStep")
	end
	local function arrowCount()
		local n = 0
		for _, inst in workspace.Map.Treadmills:GetDescendants() do
			if inst.Name == "TutorialArrow" then
				n += 1
			end
		end
		return n
	end
	waitFor(function()
		return tutorialStep() ~= nil
	end, 30)
	check("tutorial starts at step 1", tutorialStep() == 1, tutorialStep())
	waitFor(function()
		return card ~= nil and card.Visible and arrowCount() > 0
	end, 3)
	check("tutorial card shown", card ~= nil and card.Visible and string.find(cardText.Text, "treadmill", 1, true) ~= nil, cardText and cardText.Text)
	check("tutorial arrow to treadmill", arrowCount() == 1, arrowCount())
	do
		local arrow = workspace.Map.Treadmills:FindFirstChild("TutorialArrow", true)
		local model = arrow and arrow.Parent and arrow.Parent.Parent
		check("arrow points at a basic treadmill", model ~= nil and model:GetAttribute("World") == nil, model and model:GetAttribute("World"))
		local marker = player.PlayerGui:FindFirstChild("TutorialMarker")
		check("tutorial marker above treadmill", marker ~= nil and marker.Adornee ~= nil, "")
		local worldCount = 0
		for _, m in workspace.Map.Treadmills:GetChildren() do
			if m:GetAttribute("World") ~= nil then
				worldCount += 1
			end
		end
		check("world treadmills are marked", worldCount == 3 * #Config.WORLDS, worldCount)
	end
	tp(8, 5, 46) -- звичайна бігова доріжка
	waitFor(function()
		return tutorialStep() == 2
	end, 3)
	task.wait(0.4)
	check("tutorial step 2 on treadmill", tutorialStep() == 2, tutorialStep())
	check("tutorial training text and bar", card.Visible and card.Bar.Visible and string.find(cardText.Text, "Stay here", 1, true) ~= nil, cardText.Text)
	check("tutorial arrow removed", arrowCount() == 0 and player.PlayerGui:FindFirstChild("TutorialMarker") == nil, arrowCount())
	local rhythm = hudGui:FindFirstChild("Rhythm")
	check("rhythm bar hidden while learning", rhythm ~= nil and rhythm.Visible == false and player:GetAttribute("Training") == true, player:GetAttribute("Training"))
	task.wait(1.2)

	------------------------------------------------------------------
	-- A. Початковий стан, щоденна нагорода, бігова доріжка
	------------------------------------------------------------------
	local st
	for _ = 1, 40 do
		st = buy("get")
		if st.message ~= "Still loading your data" then
			break
		end
		task.wait(0.5)
	end
	check("start cups 301 (300 studio + 1 daily)", st.cups == 301, st.cups)
	check("start speed >= 3300", st.speed >= 3300, st.speed)
	check("start rebirths 0", st.rebirths == 0, st.rebirths)
	local baseMult = 1 + 301 * Config.CUP_MULT_BONUS
	check("GainMult base", near(player:GetAttribute("GainMult"), baseMult), player:GetAttribute("GainMult"))

	task.wait(1.2)
	local s0 = speed.Value
	task.wait(1.3)
	local basicGain = speed.Value - s0
	check("treadmill gives speed", basicGain > 0, basicGain)
	check("OnTreadmill attr", player:GetAttribute("OnTreadmill") == true, player:GetAttribute("OnTreadmill"))
	local beltOn = false
	for _, m in workspace.Map.Treadmills:GetChildren() do
		local belt = m:FindFirstChild("Belt")
		if belt and (belt:GetAttribute("BeltSpeed") or 0) > 0 then
			beltOn = true
		end
	end
	check("belt moving attr", beltOn, "")

	------------------------------------------------------------------
	-- B. Магазин: сліди
	------------------------------------------------------------------
	local r = buy("buy", "white")
	check("buy trail white", r.ok and r.cups == 300 and r.equipped == "white", r.message)
	task.wait(0.4)
	check("TrailBoost 2", player:GetAttribute("TrailBoost") == 2, player:GetAttribute("TrailBoost"))
	check("trail on character", getRoot():FindFirstChild("ShopTrail") ~= nil, "")
	r = buy("buy", "white")
	check("buy twice refused", r.ok == false, r.message)
	r = buy("unequip", "white")
	task.wait(0.4)
	check("unequip trail", r.ok and player:GetAttribute("TrailBoost") == 0 and getRoot():FindFirstChild("ShopTrail") == nil, r.message)
	r = buy("equip", "white")
	check("equip trail", r.ok and r.equipped == "white", r.message)
	r = buy("buy", "nope")
	check("unknown item refused", r.ok == false, r.message)
	r = buy("equip", "rainbow")
	check("equip not owned refused", r.ok == false, r.message)
	r = buy("buy", "gold")
	check("buy trail gold", r.ok and r.cups == 280 and r.equipped == "gold", r.message)
	task.wait(0.4)
	check("TrailBoost 22", player:GetAttribute("TrailBoost") == 22, player:GetAttribute("TrailBoost"))

	------------------------------------------------------------------
	-- C. Магазин: улюбленці
	------------------------------------------------------------------
	r = buy("buyPet", "dog")
	check("buy pet dog", r.ok and r.cups == 275 and r.petEquipped == "dog", r.message)
	task.wait(0.5)
	local pet = getChar():FindFirstChild("Pet")
	check("pet model on character", pet ~= nil and pet.PrimaryPart ~= nil, pet and #pet:GetChildren())
	check("GainMult x1.5 with dog", near(player:GetAttribute("GainMult"), baseMult * 1.5), player:GetAttribute("GainMult"))
	if pet and pet.PrimaryPart then
		local gap = (pet.PrimaryPart.Position - getRoot().Position).Magnitude
		check("pet stays near player", gap < 12, gap)
	end
	r = buy("buyPet", "unicorn")
	check("buy pet unicorn", r.ok and r.cups == 25 and r.petEquipped == "unicorn", r.message)
	task.wait(0.5)
	pet = getChar():FindFirstChild("Pet")
	check("unicorn has horn", pet ~= nil and pet:FindFirstChild("PetHorn") ~= nil, "")
	check("GainMult x8 with unicorn", near(player:GetAttribute("GainMult"), baseMult * 8), player:GetAttribute("GainMult"))
	r = buy("unequipPet", "unicorn")
	task.wait(0.4)
	check("unequip pet", r.ok and getChar():FindFirstChild("Pet") == nil, r.message)
	check("GainMult back to base", near(player:GetAttribute("GainMult"), baseMult), player:GetAttribute("GainMult"))
	r = buy("equipPet", "cat")
	check("equip pet not owned refused", r.ok == false, r.message)
	r = buy("equipPet", "dog")
	task.wait(0.4)
	check("equip pet dog", r.ok and getChar():FindFirstChild("Pet") ~= nil, r.message)

	------------------------------------------------------------------
	-- D. Світи: закрита доріжка, покупка, швидша доріжка
	------------------------------------------------------------------
	local noteIdx = #notes + 1
	print("[T] info before world pad: starts", starts, "status", status.Value, "pos", getRoot().Position)
	waitFor(function()
		return tutorialStep() == 3
	end, 8)
	check("tutorial step 3 after training", tutorialStep() == 3 and player:GetAttribute("TutorialProgress") == 1, tutorialStep())
	task.wait(0.4)
	check("tutorial says step off treadmill", card.Visible and string.find(cardText.Text, "Step off", 1, true) ~= nil, cardText.Text)
	-- Переходимо між доріжками не в ту мить, коли сервер набирає учасників забігу
	waitFor(function()
		local n = intermissionLeft()
		return n ~= nil and n >= 3
	end, 30)
	tp(-120, 5, -120) -- доріжка світу «пустеля»
	task.wait(1.3)
	do
		local pos = getRoot().Position
		local best, bestDist
		for _, m in workspace.Map.Treadmills:GetChildren() do
			local belt = m:FindFirstChild("Belt")
			if belt then
				local dist = (Vector3.new(belt.Position.X, 0, belt.Position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
				if not bestDist or dist < bestDist then
					best, bestDist = belt, dist
				end
			end
		end
		local info = cmd:InvokeServer("info")
		print(
			"[T] info on world pad: client pos", pos,
			"server pos", info and info.pos,
			"nearest belt", best and best.Position, "dist", bestDist,
			"belts", #workspace.Map.Treadmills:GetChildren(),
			"starts", starts, "status", status.Value,
			"OnTreadmill", player:GetAttribute("OnTreadmill")
		)
	end
	local a = speed.Value
	task.wait(1.3)
	check("locked world treadmill gives nothing", speed.Value == a, speed.Value - a)
	check("lock notice shown", sawNote("🔒", noteIdx), notes[#notes])
	r = buy("buyWorld", "city")
	check("buy world without cups refused", r.ok == false, r.message)
	r = buy("buyWorld", "desert")
	check("buy world desert", r.ok and r.cups == 15 and table.find(r.worlds, "desert") ~= nil, r.message)
	task.wait(0.7)
	a = speed.Value
	task.wait(1.6)
	local worldGain = speed.Value - a
	check("world treadmill gives speed", worldGain > 0, worldGain)
	print("[T] info gains: basic", basicGain, "world(with dog)", worldGain)
	check("treadmill skipped rounds", starts == 0, starts)

	------------------------------------------------------------------
	-- E. Переродження
	------------------------------------------------------------------
	if speed.Value < Config.rebirthNeed(0) then
		r = buy("rebirth")
		check("rebirth refused when slow", r.ok == false, r.message)
	end
	cmd:InvokeServer("speed", Config.rebirthNeed(0))
	task.wait(0.4)
	local m0 = player:GetAttribute("GainMult")
	r = buy("rebirth")
	check("rebirth ok", r.ok == true and r.rebirths == 1, r.message)
	task.wait(0.5)
	check("rebirth doubles GainMult", near(player:GetAttribute("GainMult"), m0 * 2), player:GetAttribute("GainMult"))
	check("rebirth reset speed", speed.Value < 50000, speed.Value)
	local rb = player:FindFirstChild("Rebirths")
	check("Rebirths value 1", rb ~= nil and rb.Value == 1, rb and rb.Value)
	check("rebirthNeed doubled", r.rebirthNeed == Config.rebirthNeed(1), r.rebirthNeed)

	------------------------------------------------------------------
	-- E2. Тренування в ритм і щоденні завдання
	------------------------------------------------------------------
	do
		local trainHit = remotes:WaitForChild("TrainHit")
		local period = Config.BEAT_PERIOD
		local function combo()
			return player:GetAttribute("Combo") or 0
		end
		-- Чекає наступного удару ритму (плюс зсув) за часом сервера
		local function waitBeat(offset)
			local now = workspace:GetServerTimeNow()
			local target = (math.floor(now / period) + 1) * period + offset
			if target - now < 0.25 then
				target += period
			end
			task.wait(target - now)
		end
		waitFor(function()
			return player:GetAttribute("Training") == true
		end, 3)
		check("rhythm bar shown on treadmill", rhythm.Visible and rhythm.Track.Knob ~= nil and rhythm.Hit ~= nil, player:GetAttribute("Training"))
		local a0 = speed.Value
		task.wait(2.05)
		local plain = speed.Value - a0
		waitBeat(0)
		trainHit:FireServer()
		trainHit:FireServer()
		trainHit:FireServer()
		task.wait(0.3)
		check("rhythm: one hit per beat", combo() == 1, combo())
		for _ = 2, Config.COMBO_MAX do
			waitBeat(0)
			trainHit:FireServer()
		end
		task.wait(0.3)
		check("rhythm: combo reaches max", combo() == Config.COMBO_MAX, combo())
		check("rhythm: combo label", string.find(rhythm.Combo.Text, "x3.0", 1, true) ~= nil, rhythm.Combo.Text)
		a0 = speed.Value
		task.wait(2.05)
		local boosted = speed.Value - a0
		check("rhythm: combo multiplies gain", plain > 0 and boosted / plain > 2, ("%d vs %d"):format(boosted, plain))
		waitBeat(period * 0.4)
		trainHit:FireServer()
		task.wait(0.3)
		check("rhythm: off-beat hit resets combo", combo() == 0, combo())
		waitBeat(0)
		trainHit:FireServer()
		task.wait(0.3)
		check("rhythm: combo starts again", combo() == 1, combo())
		task.wait(period * 3.2)
		check("rhythm: combo fades when idle", combo() == 0, combo())

		local HttpService = game:GetService("HttpService")
		local ok, list = pcall(function()
			return HttpService:JSONDecode(player:GetAttribute("Quests"))
		end)
		check("quests: three today", ok and type(list) == "table" and #list == 3, player:GetAttribute("Quests"))
		local button = hudGui:FindFirstChild("QuestsButton")
		local panel = hudGui:FindFirstChild("QuestsPanel")
		check("quests: button with counter", button ~= nil and string.match(button.Text, "Quests %d/3") ~= nil, button and button.Text)
		check("quests: panel rows filled", panel ~= nil and panel.Quest1.Text ~= "" and panel.Quest3.Text ~= "" and panel.Visible == false, panel and panel.Quest1.Text)
	end

	------------------------------------------------------------------
	-- F. Інтерфейс, таблиця найкращих, звуки
	------------------------------------------------------------------
	local pg = player:WaitForChild("PlayerGui")
	do
		local owned = "," .. (player:GetAttribute("Stickers") or "") .. ","
		for _, id in { "train", "buy", "combo" } do
			check("sticker " .. id, string.find(owned, "," .. id .. ",", 1, true) ~= nil, owned)
		end
		check("daily streak known", (player:GetAttribute("DailyStreak") or 0) >= 1, player:GetAttribute("DailyStreak"))
		check("gift is on its way", (player:GetAttribute("GiftAt") or 0) > 0, player:GetAttribute("GiftAt"))
		if (player:GetAttribute("GiftAt") or 0) > workspace:GetServerTimeNow() then
			local cupsBefore = cups.Value
			check("gift cannot be opened early", buy("gift").ok == false and cups.Value == cupsBefore, cups.Value - cupsBefore)
		end
		local giftsGui = pg:FindFirstChild("GiftsGui")
		check("no friend bonus when alone", #Players:GetPlayers() > 1 or player:GetAttribute("FriendHere") ~= true, player:GetAttribute("FriendHere"))
		check("invite button built", giftsGui ~= nil and giftsGui.Panel:FindFirstChild("Invite") ~= nil, "")
		check("gifts window built", giftsGui ~= nil and giftsGui.Panel.Calendar:FindFirstChild("Cell" .. Config.DAILY_MAX_STREAK) ~= nil, "")
		local album = pg:FindFirstChild("StickersGui")
		local grid = album and album:FindFirstChild("Panel") and album.Panel:FindFirstChild("Grid")
		check("sticker album built", grid ~= nil and grid:FindFirstChild(Config.STICKERS[#Config.STICKERS].id) ~= nil, "")
		check("sticker album closed at first", album ~= nil and album.Panel.Visible == false, "")
		if album and giftsGui then
			album.Panel.Visible = true
			giftsGui.Panel.Visible = true
			task.wait(0.2)
			check("windows close each other", album.Panel.Visible == false and giftsGui.Panel.Visible, "")
			giftsGui.Panel.Visible = false
		end
	end
	local shopGui = pg:FindFirstChild("ShopGui")
	local panel = shopGui and shopGui:FindFirstChild("Panel")
	check("ShopGui built", panel ~= nil and shopGui:FindFirstChild("OpenShop") ~= nil, "")
	if panel then
		local function rows(page)
			local n = 0
			local frame = panel:FindFirstChild(page)
			for _, c in (frame and frame:GetChildren() or {}) do
				if c:IsA("Frame") then
					n += 1
				end
			end
			return n
		end
		check("shop rows trails", rows("trails") == #Config.TRAILS, rows("trails"))
		check("shop rows pets", rows("pets") == #Config.PETS, rows("pets"))
		check("shop rows worlds", rows("worlds") == #Config.WORLDS, rows("worlds"))
		check("shop rows trophies", rows("trophies") == #Config.TROPHIES + #Config.HATS, rows("trophies"))
		check("shop rebirth card", rows("rebirth") == 1, rows("rebirth"))
	end
	check("HUD built", pg:FindFirstChild("TornadoHUD") ~= nil, "")
	check("SoundGui built", pg:FindFirstChild("SoundGui") ~= nil and pg.SoundGui:FindFirstChild("Mute") ~= nil, "")

	local LocalizationService = game:GetService("LocalizationService")
	local Language = require(RS:WaitForChild("Language"))
	local ukTable = LocalizationService:FindFirstChild("Ukrainian")
	check("uk: table installed", ukTable ~= nil and #ukTable:GetEntries() == #Language.UKRAINIAN, ukTable and #ukTable:GetEntries())
	local gotTranslator, uk = pcall(function()
		return LocalizationService:GetTranslatorForLocaleAsync("uk")
	end)
	check("uk: translator", gotTranslator, uk)
	if gotTranslator then
		local cases = {
			{ "shop title", "🛒 Shop", "🛒 Магазин" },
			{ "pet name", Config.PETS[1].name, "Песик" },
			{ "countdown", ("Level %d · Get ready... %d"):format(3, 2), "Рівень 3 · Приготуйся... 2" },
			{ "quest row", ("%s %s  ·  %d/%d"):format("✅", Config.QUESTS[1].text, 1, 2), "✅ Втечи від торнадо 2 рази  ·  1/2" },
			{ "round info", ("%s %s track  ·  %s"):format("🏜️", Config.WORLDS[1].name, Config.EVENTS.fog), "🏜️ Траса: Пустеля  ·  🌫️ Густий туман" },
			{ "round info no event", ("%s %s track"):format("🌳", "Meadow"), "🌳 Траса: Луг" },
			{ "round info twister", ("%s %s track  ·  %s"):format("🏙️", Config.WORLDS[3].name, Config.EVENTS.twister), "🏙️ Траса: Місто  ·  🌪️ Малі смерчі на трасі" },
			{ "world sign", ("%s %s\nspeed ×%d · %d 🏆 in the shop"):format("❄️", Config.WORLDS[2].name, 8, 40), "❄️ Зима\nшвидкість ×8 · 40 🏆 у магазині" },
			{ "world bought", ("You bought the %s world! Its treadmills are in the lobby"):format(Config.WORLDS[1].name), "Куплено світ «Пустеля»! Його бігові доріжки стоять у лобі" },
			{ "price button", ("Buy %d 🏆"):format(15), "Купити 15 🏆" },
			{ "finish note", ("%s 🏆 You escaped the tornado! +%d 🏆, +%d ⚡"):format("🥇 1st place!", 3, 40), "🥇 1 місце! 🏆 Ти втік від торнадо! +3 🏆, +40 ⚡" },
			{ "daily reward", ("🎁 Daily reward, day %d: +%d 🏆, +%d ⚡"):format(2, 3, 50), "🎁 Щоденна нагорода, день 2: +3 🏆, +50 ⚡" },
			{ "combo", ("Combo x%.1f"):format(1.4), "Комбо x1.4" },
		}
		for _, case in cases do
			local got = uk:Translate(game, case[2])
			check("uk: " .. case[1], got == case[3], got)
		end
	end

	local board = workspace.Map:FindFirstChild("TopBoard")
	local boardText = board and board:FindFirstChild("Rows", true)
	local boardTitle = board and board:FindFirstChild("Title", true)
	check("top board title translatable, names not", boardTitle ~= nil and boardTitle.AutoLocalize and boardText ~= nil and not boardText.AutoLocalize, boardTitle and boardTitle.Text)
	waitFor(function()
		return boardText ~= nil and string.find(boardText.Text, player.Name, 1, true) ~= nil
	end, 12)
	check("top board lists me", boardText ~= nil and string.find(boardText.Text, player.Name, 1, true) ~= nil, boardText and boardText.Text)

	local rockSound = Instance.new("Sound")
	rockSound.Name = "rock"
	rockSound.SoundId = "rbxassetid://" .. Config.SOUNDS.rock
	rockSound.Parent = SoundService
	local deadline = os.clock() + 15
	for _, name in { "windLoop", "roarLoop", "musicLobby", "musicRace", "thunder", "win", "gust", "buy", "chime", "beep", "caught", "rock" } do
		local s = SoundService:FindFirstChild(name)
		if s then
			while not s.IsLoaded and os.clock() < deadline do
				task.wait(0.2)
			end
		end
		check("sound " .. name, s ~= nil and s.IsLoaded and s.TimeLength > 0, s and s.TimeLength)
	end
	rockSound:Destroy()
	local lobbyMusic = SoundService:FindFirstChild("musicLobby")
	check("lobby music playing", lobbyMusic ~= nil and lobbyMusic.IsPlaying and lobbyMusic.Volume > 0.05, lobbyMusic and lobbyMusic.Volume)
	print("[T] info before rounds: pos", getRoot().Position, "starts", starts, "tornado", workspace:FindFirstChild("Tornado"))
	check("sfx buy fired", (sfx.buy or 0) >= 5, sfx.buy)
	check("sfx chime fired (daily or rebirth)", (sfx.chime or 0) >= 1, sfx.chime)
	check("daily reward note", sawNote("Daily reward"), "")

	------------------------------------------------------------------
	-- G. Забіги з усіма подіями й темами
	------------------------------------------------------------------
	cmd:InvokeServer("speed", 60000)
	local roadByTheme = {}

	local function runRound(event, theme, mode)
		local label = ("round %s/%s"):format(event, theme)
		cmd:InvokeServer("force", event, theme)
		local starts0, notes0, gusts0, flungs0 = starts, #notes + 1, gusts, flungs
		local sp0, sfx0 = table.clone(spawned), table.clone(sfx)
		local function d(name)
			return (spawned[name] or 0) - (sp0[name] or 0)
		end
		local function ds(name)
			return (sfx[name] or 0) - (sfx0[name] or 0)
		end
		waitFor(function()
			return intermissionLeft() ~= nil
		end, 25)
		local cups0, level0 = cups.Value, level.Value
		local extra0 = #notes + 1
		tp(0, 5, 0)
		local started = waitFor(function()
			return starts > starts0
		end, 45)
		check(label .. " started", started, status.Value)
		if not started then
			return
		end
		task.wait(0.5)
		check(label .. " at start line", getRoot().Position.Z >= Config.START_Z - 5, getRoot().Position.Z)
		local info = roundInfo.Value
		local infoOk = string.find(info, " track", 1, true) ~= nil
		if event ~= "none" then
			infoOk = infoOk and string.find(info, Config.EVENTS[event], 1, true) ~= nil
		end
		check(label .. " RoundInfo", infoOk, info)
		check(label .. " RoundEvent attr", RS:GetAttribute("RoundEvent") == event, RS:GetAttribute("RoundEvent"))
		local scenery = workspace.Map:FindFirstChild("Scenery")
		check(label .. " scenery", scenery ~= nil and #scenery:GetChildren() > 20, scenery and #scenery:GetChildren())
		local road = workspace.Map:FindFirstChild("Road", true)
		roadByTheme[theme] = road and (road.Material.Name .. " " .. tostring(road.Color)) or "?"
		check(label .. " beep sfx", ds("beep") >= 1, ds("beep"))

		local go = waitFor(function()
			return status:GetAttribute("Phase") == "race"
		end, 10)
		check(label .. " race began", go, status.Value)
		-- Тест грає сам, тож забіг доповнюють боти-бігуни
		local botsWanted = math.max(0, math.min(#Config.BOTS, Config.BOT_FILL_TO - 1))
		check(label .. " bot runners join", d("BotRunner") == botsWanted, ("%d expected %d"):format(d("BotRunner"), botsWanted))
		-- Привид найкращого забігу біжить лише в того, хто вже втікав
		local best0 = player:GetAttribute("BestTime") or 0
		-- Рекорд відстані: прапорець на смужці й нагадування перед стартом лише в того, хто бігав, але ще не втікав
		local meters0 = player:GetAttribute("BestMeters") or 0
		local flagWanted = meters0 > 0 and meters0 < Config.TRACK_LENGTH
		check(label .. " best run reminder", sawNote("Your best run", notes0) == flagWanted, meters0)
		task.wait(0.2)
		local ghost = workspace:FindFirstChild("BestGhost")
		check(label .. " ghost of the best run", (ghost ~= nil) == (best0 > 0), best0)
		if event == "lightning" then
			local bot = workspace.Map.Hazards:FindFirstChild("BotRunner")
			local z0 = bot and bot.PrimaryPart and bot.PrimaryPart.Position.Z
			task.wait(1.5)
			local z1 = bot and bot.PrimaryPart and bot.PrimaryPart.Position.Z
			check(label .. " bot runs forward", z0 ~= nil and z1 ~= nil and z1 > z0 + 5, ("%s -> %s"):format(tostring(z0), tostring(z1)))
		end
		check(label .. " pickups on track", d("BoostPad") == 22 and d("ShieldPickup") == 7 and d("CupPickup") == Config.TRACK_CUPS, ("%d/%d/%d"):format(d("BoostPad"), d("ShieldPickup"), d("CupPickup")))
		if event == "lightning" then
			local hud = player.PlayerGui.TornadoHUD
			task.wait(0.3)
			check(label .. " race bar shown", hud.RaceBar.Visible and hud.RaceBar:FindFirstChild("Me") ~= nil, hud.RaceBar.Visible)
			local flag = hud.RaceBar:FindFirstChild("Best")
			check(label .. " best run flag", flag ~= nil and flag.Visible == flagWanted, flag and flag.Visible)
			check(label .. " countdown says go", hud.Countdown.Text == "RUN!", hud.Countdown.Text)
		end
		if event == "lightning" then
			task.wait(0.4)
			local card = player.PlayerGui.TornadoHUD:FindFirstChild("Tutorial")
			check(label .. " tutorial run hint", card ~= nil and card.Visible and string.find(card.Text.Text, "Run forward", 1, true) ~= nil, card and card.Text.Text)
		end
		if event == "lightning" then
			local rm = SoundService:FindFirstChild("musicRace")
			check(label .. " race music audible", rm ~= nil and rm.IsPlaying and rm.Volume > 0.05, rm and rm.Volume)
		end

		if mode == "caught" then
			local caught = waitFor(function()
				return sawNote("caught you", notes0)
			end, 30)
			check(label .. " caught note", caught, notes[#notes])
			-- Хто вже втікав, у того рекорд — уся траса, і спійманий забіг його не міняє
			local meters1 = player:GetAttribute("BestMeters") or 0
			check(label .. " best run kept", meters1 >= meters0 and (meters1 > 0 or not caught), ("%d -> %d"):format(meters0, meters1))
			check(label .. " best run note", sawNote("New best run", notes0) == (meters0 > 0 and meters1 > meters0), ("%d -> %d"):format(meters0, meters1))
			-- Перед тим як торнадо наздожене, раз за забіг буває ривок
			check(label .. " close-call burst note", sawNote("tornado is close", notes0), notes[#notes])
			check(label .. " flung event", flungs > flungs0, flungs - flungs0)
			check(label .. " caught sfx", ds("caught") >= 1, ds("caught"))
			local died = waitFor(function()
				local c = player.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				return h == nil or h.Health <= 0
			end, 8)
			check(label .. " died", died, "")
			local respawned = waitFor(function()
				local c = player.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				return h ~= nil and h.Health > 0 and c:FindFirstChild("HumanoidRootPart") ~= nil
			end, 15)
			check(label .. " respawned", respawned, "")
			task.wait(2)
			check(label .. " pet after respawn", getChar():FindFirstChild("Pet") ~= nil, "")
			check(label .. " trail after respawn", getRoot():FindFirstChild("ShopTrail") ~= nil, "")
			local dropped = waitFor(function()
				return level.Value == math.max(1, level0 - 1)
			end, 12)
			check(label .. " level down", dropped, ("%d -> %d"):format(level0, level.Value))
			return
		end

		-- Камінь Сили й перекид: біжимо в перешкоди, поки заряди не скінчаться, і ще в одну
		if event == "none" then
			local CollectionService = game:GetService("CollectionService")
			check(label .. " no gem at the start", player:GetAttribute("GemLeft") == 0, player:GetAttribute("GemLeft"))
			check(label .. " gems on track", d("GemPickup") == #Config.GEM_SPOTS * 3, d("GemPickup"))
			local gemZ = Config.START_Z + Config.GEM_SPOTS[1]
			-- Легка річ розсипається, але з ніг не збиває
			local toy
			for _, item in CollectionService:GetTagged("Obstacle") do
				if item:GetAttribute("Light") and item.CanCollide and (not toy or item.Position.Z < toy.Position.Z) then
					toy = item
				end
			end
			check(label .. " light things on track", toy ~= nil, "")
			if toy then
				local at, hum = toy.Position, getChar():WaitForChild("Humanoid")
				tp(at.X, 4, at.Z - 14)
				hum:MoveTo(Vector3.new(at.X, 3, at.Z + 20))
				check(label .. " light thing smashed", waitFor(function()
					return not toy.CanCollide
				end, 4), toy.CanCollide)
				task.wait(0.2)
				check(label .. " light thing does not knock down", not hum.PlatformStand, "")
			end
			tp(0, 4, gemZ - 12)
			getChar():WaitForChild("Humanoid"):MoveTo(Vector3.new(0, 3, gemZ + 12))
			check(label .. " gem taken", waitFor(function()
				return player:GetAttribute("GemLeft") == Config.GEM_CHARGES
			end, 4), player:GetAttribute("GemLeft"))
			local gem = player:GetAttribute("Gem")
			print("[T] info gem", gem)
			for i = 1, Config.GEM_CHARGES + 1 do
				local fromZ, target = getRoot().Position.Z + 40, nil
				for _, item in CollectionService:GetTagged("Obstacle") do
					local z = item.Position.Z
					if item.CanCollide and not item:GetAttribute("Light") and z > fromZ and (not target or z < target.Position.Z) then
						target = item
					end
				end
				if not target then
					check(label .. " obstacle to hit", false, i)
					break
				end
				local hum = getChar():WaitForChild("Humanoid")
				local at = target.Position
				tp(at.X, 4, at.Z - 18)
				hum:MoveTo(Vector3.new(at.X, 3, at.Z + 30))
				local fell = false
				local smashed = waitFor(function()
					fell = fell or hum.PlatformStand
					return not target.CanCollide
				end, 4)
				check(label .. " obstacle smashed " .. i, smashed, target.CanCollide)
				local strong = i <= Config.GEM_CHARGES
				local power = if strong then Config.gemPower(gem, at.Z) else ""
				task.wait(0.2)
				fell = fell or hum.PlatformStand
				check(label .. " tumble without a gem or leap on jelly " .. i, fell == (not strong or power == "jelly"), ("%s %s"):format(power, tostring(fell)))
				check(label .. " charges left " .. i, waitFor(function()
					return player:GetAttribute("GemLeft") == math.max(0, Config.GEM_CHARGES - i)
				end, 2), player:GetAttribute("GemLeft"))
				task.wait(1.6) -- доки закінчиться стрибок на желе або крижана брила збиває інші перешкоди
			end
			task.wait(Config.TUMBLE_TIME + 0.3)
			check(label .. " back on feet", not getChar():WaitForChild("Humanoid").PlatformStand, "")
		end

		local maxDensity, minWalk, maxWalk = 0, math.huge, 0
		local sawShield, sawBoosted = false, false
		local z = getRoot().Position.Z
		-- Ковзаємо трасою через найближчий бонус попереду, щоб зібрати їх усі
		local function pickupX()
			local folder = workspace.Map:FindFirstChild("Hazards")
			local bestX, bestGap = 0, math.huge
			for _, item in (folder and folder:GetChildren() or {}) do
				local n = item.Name
				if n == "BoostPad" or n == "ShieldPickup" or n == "CupPickup" then
					local gap = item.Position.Z - z
					if gap > -3 and gap < bestGap then
						bestX, bestGap = item.Position.X, gap
					end
				end
			end
			return bestX
		end
		local conn = RunService.RenderStepped:Connect(function(dt)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not root or not hum then
				return
			end
			z += hum.WalkSpeed * dt
			minWalk = math.min(minWalk, hum.WalkSpeed)
			maxWalk = math.max(maxWalk, hum.WalkSpeed)
			sawShield = sawShield or player:GetAttribute("Shield") == true
			sawBoosted = sawBoosted or player:GetAttribute("Boosted") == true
			root.AssemblyLinearVelocity = Vector3.zero
			char:PivotTo(CFrame.new(pickupX(), 6, z))
			local atm = Lighting:FindFirstChildOfClass("Atmosphere")
			if atm then
				maxDensity = math.max(maxDensity, atm.Density)
			end
		end)
		local walk0 = getChar():WaitForChild("Humanoid").WalkSpeed
		task.wait(9)
		local midZ = z
		z = math.max(z, FINISH_Z - 60)
		local finished = waitFor(function()
			return sawNote("escaped the tornado", notes0)
		end, 10)
		conn:Disconnect()
		check(label .. " finished", finished, notes[#notes])
		local mult = if event == "golden" then 2 else 1
		task.wait(0.3)
		-- Крім кубків за фініш, у забігу бувають кубки з траси й нагороди за завдання
		local extras = countNotes("cup on the track", extra0)
			+ Config.QUEST_REWARD * countNotes("Quest done", extra0)
			+ Config.QUEST_ALL_BONUS * countNotes("All of today's quests", extra0)
			+ Config.STICKER_ROW_REWARD * countNotes("full row of stickers", extra0)
			+ Config.FRIEND_CUPS * countNotes("Playing with a friend", extra0)
		local expected = level0 * Config.CUPS_PER_LEVEL * mult + extras
		-- Проти ботів є місце й медаль, але кубків за перше місце не додають (перевірка кубків нижче)
		check(label .. " place medal against bots", botsWanted == 0 or sawNote("place!", notes0), notes[#notes])
		check(label .. " cups reward", cups.Value - cups0 == expected, ("%d expected %d (extras %d)"):format(cups.Value - cups0, expected, extras))
		check(label .. " boost pad speeds up", sawBoosted and maxWalk >= math.min(Config.MAX_WALKSPEED, walk0 * 1.5) - 1, ("%.0f -> %.0f"):format(walk0, maxWalk))
		check(label .. " shield picked up", sawShield, "")
		check(label .. " shield cleared after race", waitFor(function()
			return player:GetAttribute("Shield") ~= true
		end, 8), "")
		check(label .. " win sfx", ds("win") >= 1, ds("win"))
		do
			local okRows, data = pcall(function()
				return game:GetService("HttpService"):JSONDecode(RS:GetAttribute("Results"))
			end)
			local mine
			for _, item in (okRows and data.rows or {}) do
				if item.id == player.UserId then
					mine = item
				end
			end
			check(label .. " results row", mine ~= nil and mine.order ~= nil and mine.time ~= nil and mine.cups == level0 * Config.CUPS_PER_LEVEL * mult, mine and mine.cups)
			check(label .. " results has bots", okRows and #data.rows == 1 + botsWanted, okRows and #data.rows)
			check(label .. " results shown in lobby", waitFor(function()
				return player.PlayerGui.ResultsGui.Panel.Visible
			end, 8), "")
		end
		local best1 = player:GetAttribute("BestTime") or 0
		check(label .. " best time saved", best1 > 0 and (best0 == 0 or best1 <= best0), ("%.1f -> %.1f"):format(best0, best1))
		check(label .. " best run is the whole track", player:GetAttribute("BestMeters") == Config.TRACK_LENGTH, player:GetAttribute("BestMeters"))
		local album = "," .. (player:GetAttribute("Stickers") or "") .. ","
		check(label .. " theme sticker", string.find(album, ",theme_" .. theme .. ",", 1, true) ~= nil, album)
		if event == "lightning" then
			task.wait(0.5)
			local card = player.PlayerGui.TornadoHUD:FindFirstChild("Tutorial")
			check(label .. " tutorial step 4 (shop)", player:GetAttribute("TutorialStep") == 4 and card ~= nil and string.find(card.Text.Text, "shop", 1, true) ~= nil, player:GetAttribute("TutorialStep"))
		elseif event == "wind" then
			check(label .. " tutorial finished", player:GetAttribute("TutorialStep") == 0 and player.PlayerGui.TornadoHUD:FindFirstChild("Tutorial") == nil, player:GetAttribute("TutorialStep"))
		end
		local up = waitFor(function()
			return level.Value == level0 + 1
		end, 5)
		check(label .. " level up", up, ("%d -> %d"):format(level0, level.Value))

		local hazards = d("StrikeMark") + d("Bolt") + d("FallingRock") + d("MiniTwister")
		if event == "lightning" then
			check(label .. " strikes", d("StrikeMark") >= 2 and d("Bolt") >= 1, ("marks %d bolts %d"):format(d("StrikeMark"), d("Bolt")))
			check(label .. " thunder sfx", ds("thunder") >= 1, ds("thunder"))
		elseif event == "wind" then
			check(label .. " gusts", gusts - gusts0 >= 1 and ds("gust") >= 1, gusts - gusts0)
		elseif event == "debris" then
			check(label .. " rocks", d("FallingRock") >= 3, d("FallingRock"))
		elseif event == "twister" then
			check(label .. " mini twisters", d("MiniTwister") >= 1, d("MiniTwister"))
		else
			check(label .. " no hazards", hazards == 0, hazards)
		end
		if event == "fog" then
			check(label .. " fog density", maxDensity >= 0.6, maxDensity)
		end
		print(
			("[T] info %s: walk %.0f minWalk %.0f ran to z=%.0f maxDensity %.2f stunNotes %s"):format(
				label,
				walk0,
				minWalk,
				midZ,
				maxDensity,
				tostring(sawNote("Lightning!", notes0) or sawNote("rock hit", notes0) or sawNote("twister spun", notes0))
					.. " shieldSaved "
					.. tostring(sawNote("shield saved", notes0))
			)
		)
		waitFor(function()
			return (getRoot().Position - Vector3.new(0, 4, 0)).Magnitude < 80
		end, 6)
	end

	runRound("lightning", "meadow")
	runRound("wind", "desert")
	runRound("debris", "winter")
	runRound("twister", "city")
	runRound("fog", "meadow")
	runRound("golden", "desert")
	runRound("none", "winter")
	local seen = {}
	local distinct = 0
	for theme, look in roadByTheme do
		print("[T] info road", theme, look)
		if not seen[look] then
			seen[look] = true
			distinct += 1
		end
	end
	check("themes repaint the road (4 looks)", distinct == 4, distinct)
	-- За ці забіги рівень торнадо дійшов до капелюхів
	do
		local hat = Config.HATS[1]
		local r = buy("get")
		check("hat earned", table.find(r.hats, hat.id) ~= nil and r.hatEquipped ~= "", r.hatEquipped)
		check("hat worn", getChar():FindFirstChild("WornHat") ~= nil, "")
		r = buy("unequipHat", hat.id)
		task.wait(0.3)
		check("hat taken off", r.hatEquipped == "" and getChar():FindFirstChild("WornHat") == nil, r.hatEquipped)
		r = buy("equipHat", hat.id)
		task.wait(0.3)
		check("hat put on again", r.hatEquipped == hat.id and getChar():FindFirstChild("WornHat") ~= nil, r.hatEquipped)
	end
	runRound("none", "meadow", "caught")
	cmd:InvokeServer("force", nil, nil)

	------------------------------------------------------------------
	-- H. Команди адміна (у тестовій збірці адміном є тестовий гравець)
	------------------------------------------------------------------
	waitFor(function()
		return intermissionLeft() ~= nil
	end, 20)
	tp(8, 5, 46)
	-- Зупиняємо забіги, щоб вони не заважали перевіряти команди
	cmd:InvokeServer("intermission", 600)
	local paused = waitFor(function()
		local n = intermissionLeft()
		return n ~= nil and n > 100
	end, 20)
	check("rounds paused for admin tests", paused, status.Value)
	-- Цікаві місця в лобі: батут підкидає, біля крамнички є кнопка, на вежі можна стояти
	do
		local landmarks = workspace.Map:FindFirstChild("Landmarks")
		check("lobby landmarks", landmarks ~= nil, "")
		local pad = landmarks.Trampolines:GetChildren()[1]
		tp(pad.Position.X, 6, pad.Position.Z)
		local highest = 0
		waitFor(function()
			highest = math.max(highest, getRoot().Position.Y)
			return highest > 15
		end, 4)
		check("trampoline throws the player up", highest > 15, highest)
		local prompt = landmarks.ShopCounter:FindFirstChild("OpenShop")
		check("shop stand has a button", prompt ~= nil and prompt:IsA("ProximityPrompt"), "")
		local deck = landmarks.TowerTop
		tp(deck.Position.X, deck.Position.Y + 5, deck.Position.Z)
		task.wait(1)
		check("can stand on the lookout", getRoot().Position.Y > deck.Position.Y + 1, getRoot().Position.Y)
	end
	tp(0, 5, 150) -- у лобі, не на доріжці й не рухаємось
	task.wait(0.5)
	check("chat available", say("/admin"), "")
	say("/event гроза")
	check("/event гроза", RS:GetAttribute("ForceEvent") == "lightning", RS:GetAttribute("ForceEvent"))
	say("/theme зима")
	check("/theme зима", RS:GetAttribute("ForceTheme") == "winter", RS:GetAttribute("ForceTheme"))
	say("/event випадково")
	say("/theme випадково")
	check("/event /theme випадково", RS:GetAttribute("ForceEvent") == nil and RS:GetAttribute("ForceTheme") == nil, "")
	local c0 = cups.Value
	say("/cups 5")
	check("/cups 5", cups.Value == c0 + 5, cups.Value - c0)
	do
		local trophy = Config.TROPHIES[1]
		local statue = workspace.Map.TrophyPlaza:FindFirstChild(trophy.id)
		check("trophy statue locked at first", statue ~= nil and statue:GetAttribute("Owned") == false, "")
		say("/cups " .. trophy.price)
		local before, mult0 = cups.Value, player:GetAttribute("GainMult")
		local r = buy("buyTrophy", trophy.id)
		check("buy trophy", r.ok and table.find(r.trophies, trophy.id) ~= nil and cups.Value == before - trophy.price, r.message)
		check("trophy gives no speed", player:GetAttribute("GainMult") == mult0, player:GetAttribute("GainMult"))
		task.wait(0.3)
		check("trophy statue is golden", statue:GetAttribute("Owned") == true, "")
	end
	say("/level 3")
	check("/level 3", level.Value == 3, level.Value)
	say("/fly")
	check("/fly on", player:GetAttribute("AdminFly") == true, player:GetAttribute("AdminFly"))
	say("/fly")
	check("/fly off", player:GetAttribute("AdminFly") == false, player:GetAttribute("AdminFly"))
	say("/speed 777")
	check("/speed 777", speed.Value == 777, speed.Value)
	say("/speed 500 all")
	check("/speed 500 all", speed.Value == 500, speed.Value)
	say("/speed 400 " .. string.sub(player.Name, 1, 4))
	check("/speed 400 <name prefix>", speed.Value == 400, speed.Value)
	say("/speed " .. player.Name .. " 650")
	check("/speed <name> 650 (swapped order)", speed.Value == 650, speed.Value)
	say(";speed 600")
	check(";speed 600", speed.Value == 600, speed.Value)
	say("/speed 500 nobodyhere")
	check("unknown player refused", speed.Value == 600 and sawNote("No player called"), speed.Value)
	say("/tp start")
	check("/tp start", math.abs(getRoot().Position.Z - (Config.START_Z + 8)) < 30, getRoot().Position.Z)
	say("/tp finish")
	check("/tp finish", math.abs(getRoot().Position.Z - (FINISH_Z + 10)) < 30, getRoot().Position.Z)
	say("/tp lobby")
	check("/tp lobby", getRoot().Position.Magnitude < 60, getRoot().Position)
	task.wait(3)
	local lm = SoundService:FindFirstChild("musicLobby")
	local rm = SoundService:FindFirstChild("musicRace")
	do
		local HttpService = game:GetService("HttpService")
		local list = HttpService:JSONDecode(player:GetAttribute("Quests"))
		local done, texts = 0, {}
		for _, q in list do
			if q.done then
				done += 1
			end
			table.insert(texts, ("%s %d/%d %s"):format(q.text, q.progress, q.goal, tostring(q.done)))
		end
		check("quests: at least two done after all rounds", done >= 2, table.concat(texts, " ; "))
		check("quests: rewards announced", countNotes("Quest done") == done, countNotes("Quest done"))
		check("race bar hidden in lobby", player.PlayerGui.TornadoHUD.RaceBar.Visible == false, "")
	end
	check("lobby music audible in lobby", lm ~= nil and lm.IsPlaying and lm.Volume > 0.05, lm and lm.Volume)
	check("race music silent in lobby", rm ~= nil and rm.Volume < 0.05, rm and rm.Volume)
	print("[T] info last notes:", table.concat(notes, " || ", math.max(1, #notes - 9)))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	fail += 1
	table.insert(failed, "TEST CRASHED")
	print("[T] FAIL test crashed | " .. string.gsub(tostring(err), "\n", " / "))
end
print(("[T] DONE pass=%d fail=%d failed: %s"):format(pass, fail, table.concat(failed, "; ")))

-- HUD: статус раунду, швидкість, відстань до торнадо, тряска камери, відкидання, підказка новачку
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
require(ReplicatedStorage:WaitForChild("Language")).install()
local status = ReplicatedStorage:WaitForChild("Status")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local FINISH_Z = Config.START_Z + Config.TRACK_LENGTH

local gui = Instance.new("ScreenGui")
gui.Name = "TornadoHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

-- Смуга вгорі поруч зі значками Roblox. На телефоні туди переїжджають статус, відстань і смуга забігу.
local topGui = Instance.new("ScreenGui")
topGui.Name = "TornadoTopbar"
topGui.ResetOnSpawn = false
topGui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
topGui.Parent = gui.Parent

-- На телефоні екран низький, тому панелі там тонші й притиснуті до країв, щоб середина лишалась вільною
local phone = false
local layouts = {}
local function onLayout(apply)
	table.insert(layouts, apply)
	apply(phone)
end
local function refreshLayout()
	local height = gui.AbsoluteSize.Y
	phone = height > 0 and height < Config.PHONE_HEIGHT
	for _, apply in layouts do
		apply(phone)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshLayout)
topGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshLayout)
refreshLayout()

-- Ставить панель у верхню смугу. Якщо вільного місця там мало, панель лишається під смугою.
local function placeOnTop(item, y, height)
	local free = topGui.AbsoluteSize.X - 12
	local fits = free >= 200
	local width = if fits then math.min(free, 400) else gui.AbsoluteSize.X * 0.42
	item.Parent = if fits then topGui else gui
	item.Position = UDim2.fromOffset(if fits then 6 + width / 2 else gui.AbsoluteSize.X * 0.4, y)
	item.Size = UDim2.fromOffset(width, height)
	return fits
end

local function makeLabel(name, position, size)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = position
	l.Size = size
	l.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	l.BackgroundTransparency = 0.35
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = l
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.Parent = l
	l.Parent = gui
	return l
end

-- Трохи лівіше від центру, щоб не налазити на список гравців у вузькому вікні
local statusLabel = makeLabel("Status", UDim2.new(0.4, 0, 0, 10), UDim2.new(0.42, 0, 0, 44))
local dangerLabel = makeLabel("Danger", UDim2.new(0.4, 0, 0, 60), UDim2.new(0.42, 0, 0, 36))
dangerLabel.Visible = false
local speedLabel = makeLabel("Speed", UDim2.new(0.5, 0, 1, -70), UDim2.new(0.42, 0, 0, 50))
local infoLabel = makeLabel("RoundInfo", UDim2.new(0.4, 0, 0, 102), UDim2.new(0.42, 0, 0, 30))
infoLabel.Visible = false
local toast = makeLabel("Toast", UDim2.new(0.5, 0, 0.32, 0), UDim2.new(0.5, 0, 0, 50))
toast.BackgroundTransparency = 1
toast.TextStrokeTransparency = 0
toast.Visible = false
onLayout(function(small)
	local function place(label, y, height)
		label.Parent = gui
		label.Position = UDim2.new(0.4, 0, 0, y)
		label.Size = UDim2.new(0.42, 0, 0, height)
	end
	local infoY = 102
	if small then
		placeOnTop(statusLabel, 2, 38)
		infoY = if placeOnTop(dangerLabel, 2, 24) then 8 else 56
	else
		place(statusLabel, 10, 44)
		place(dangerLabel, 60, 36)
	end
	place(infoLabel, infoY, if small then 22 else 30)
	if small then -- ліворуч на телефоні стоять кнопки магазину, завдань і альбому
		infoLabel.Position = UDim2.new(0.5, 0, 0, infoY)
		infoLabel.Size = UDim2.new(0.36, 0, 0, 22)
	end
	toast.Position = if small then UDim2.new(0.5, 0, 0, infoY + 24) else UDim2.new(0.5, 0, 0.32, 0)
	toast.Size = UDim2.new(if small then 0.6 else 0.5, 0, 0, if small then 28 else 50)
	speedLabel.Position = UDim2.new(0.5, 0, 1, if small then -34 else -70)
	speedLabel.Size = UDim2.new(if small then 0.46 else 0.42, 0, 0, if small then 30 else 50)
end)

-- Статус раунду
statusLabel.Text = status.Value
status.Changed:Connect(function()
	statusLabel.Text = status.Value
end)

-- Траса й подія поточного забігу
task.spawn(function()
	local info = ReplicatedStorage:WaitForChild("RoundInfo")
	local function show()
		infoLabel.Text = info.Value
		infoLabel.Visible = info.Value ~= ""
		local shown = info.Value
		task.delay(8, function()
			if phone and info.Value == shown then
				infoLabel.Visible = false -- на телефоні назву траси й події показуємо лише на початку
			end
		end)
	end
	info.Changed:Connect(show)
	show()
end)

-- Великі числа коротко: 12.3K, 4.5M
local function short(n)
	if n >= 1e9 then
		return ("%.1fB"):format(n / 1e9)
	elseif n >= 1e6 then
		return ("%.1fM"):format(n / 1e6)
	elseif n >= 1e4 then
		return ("%.1fK"):format(n / 1e3)
	end
	return tostring(math.floor(n))
end

-- Швидкість
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats")
	local speed = leaderstats:WaitForChild("Speed")
	local cups = leaderstats:WaitForChild("Cups")
	local rebirths = player:WaitForChild("Rebirths")
	local function refresh()
		local ws = Config.walkSpeedFor(speed.Value, player:GetAttribute("TrailBoost") or 0)
		local mult = player:GetAttribute("GainMult") or 1
		local text = ("⚡ %s  ·  🏃 %d  ·  🏆 %d  ·  x%s"):format(
			short(speed.Value),
			math.floor(ws),
			cups.Value,
			if mult >= 100 then short(mult) else ("%.1f"):format(mult)
		)
		if rebirths.Value > 0 then
			text ..= ("  ·  🔁 %d"):format(rebirths.Value)
		end
		if player:GetAttribute("Shield") then
			text ..= "  ·  🛡️"
		end
		if player:GetAttribute("Boosted") then
			text ..= "  ·  ⚡⚡"
		end
		speedLabel.Text = text
	end
	player:GetAttributeChangedSignal("Shield"):Connect(refresh)
	player:GetAttributeChangedSignal("Boosted"):Connect(refresh)
	speed.Changed:Connect(refresh)
	cups.Changed:Connect(refresh)
	rebirths.Changed:Connect(refresh)
	player:GetAttributeChangedSignal("TrailBoost"):Connect(refresh)
	player:GetAttributeChangedSignal("GainMult"):Connect(refresh)
	refresh()
end)

-- Сповіщення йдуть чергою, щоб одне не затирало інше
local toastQueue = {}
local toastBusy = false
local function showToasts()
	if toastBusy then
		return
	end
	toastBusy = true
	while #toastQueue > 0 do
		local item = table.remove(toastQueue, 1)
		toast.Text = item.text
		toast.TextColor3 = item.color or Color3.new(1, 1, 1)
		toast.Visible = true
		task.wait(if #toastQueue > 0 then 1.4 else 2.5) -- коли в черзі є ще, показуємо коротше
	end
	toast.Visible = false
	toastBusy = false
end
remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text, color)
	if #toastQueue >= 4 then
		table.remove(toastQueue, 1)
	end
	table.insert(toastQueue, { text = text, color = color })
	task.spawn(showToasts)
end)

-- Старт забігу: розвертаємо камеру вздовж траси, щоб було видно, куди бігти
remotes:WaitForChild("RoundStart").OnClientEvent:Connect(function()
	task.wait(0.15)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		local p = root.Position
		camera.CFrame = CFrame.lookAt(p + Vector3.new(0, 9, -22), p + Vector3.new(0, 3, 10))
	end
end)

-- Торнадо підхопив гравця
remotes:WaitForChild("Flung").OnClientEvent:Connect(function(velocity)
	local char = player.Character
	if not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum then
		hum.PlatformStand = true
	end
	if root then
		root.AssemblyLinearVelocity = velocity
		root.AssemblyAngularVelocity = Vector3.new(math.random(-20, 20), 40, math.random(-20, 20))
	end
end)

-- Порив бокового вітру зносить гравця вбік на пів секунди
local gustLeft, gustPush = 0, 0
remotes:WaitForChild("Gust").OnClientEvent:Connect(function(push)
	gustPush = push
	gustLeft = 0.5
end)

-- Відстань до торнадо + тряска камери
local calm = Color3.fromRGB(20, 20, 30)
local alarm = Color3.fromRGB(200, 30, 30)
RunService:BindToRenderStep("TornadoHUD", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local tornado = workspace:FindFirstChild("Tornado")
	local core = tornado and tornado:FindFirstChild("Core")
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if gustLeft > 0 and root then
		gustLeft -= dt
		local limit = Config.TRACK_WIDTH / 2 - 3
		local x = math.clamp(root.Position.X + gustPush * dt * 0.6, -limit, limit)
		root.CFrame += Vector3.new(x - root.Position.X, 0, 0)
	end
	if core and root and root.Position.Z > Config.START_Z - 150 then
		local gap = root.Position.Z - core.Position.Z - Config.TORNADO_RADIUS
		local left = FINISH_Z - root.Position.Z
		dangerLabel.Visible = true
		dangerLabel.Text = ("🌪️ behind: %d m  ·  🏁 to finish: %d m"):format(
			math.max(0, math.floor(gap)),
			math.max(0, math.floor(left))
		)
		local danger = math.clamp(1 - gap / 150, 0, 1)
		dangerLabel.BackgroundColor3 = calm:Lerp(alarm, danger)
		if danger > 0.3 then
			local m = (danger - 0.3) * (if phone then 0.3 else 0.6) -- на малому екрані тряска більше заважає
			camera.CFrame = camera.CFrame * CFrame.new((math.random() - 0.5) * m, (math.random() - 0.5) * m, 0)
		end
	else
		dangerLabel.Visible = false
	end
	-- На телефоні під час забігу відстань до торнадо стоїть на місці статусу
	local racing = phone and dangerLabel.Visible
	statusLabel.Visible = not racing
	-- Магазин і завдання за цим атрибутом ховають свої кнопки, щоб на телефоні було видно дорогу
	if (player:GetAttribute("PhoneRace") == true) ~= racing then
		player:SetAttribute("PhoneRace", racing)
	end
end)

----------------------------------------------------------------------
-- Підказка новачку. Крок веде сервер (атрибут TutorialStep: 1 — іди на доріжку, 2 — тренуйся,
-- 3 — тікай у забігу, 4 — магазин, 0 — пройдено). Тут лише картка з текстом і стрілка до доріжки.
----------------------------------------------------------------------
do

	local card = Instance.new("Frame")
	card.Name = "Tutorial"
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -82)
	card.Size = UDim2.new(0.56, 0, 0, 76)
	card.BackgroundColor3 = Color3.fromRGB(255, 214, 64)
	card.Visible = false
	card.Parent = gui
	onLayout(function(small)
		card.Position = UDim2.new(0.5, 0, 1, if small then -40 else -82)
		card.Size = UDim2.new(0.56, 0, 0, if small then 56 else 76)
	end)
	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 14)
	cardCorner.Parent = card
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = Color3.new(1, 1, 1)
	cardStroke.Thickness = 3
	cardStroke.Parent = card

	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.Position = UDim2.new(0, 12, 0, 5)
	text.Size = UDim2.new(1, -64, 1, -22)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.fromRGB(30, 30, 40)
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextWrapped = true
	text.Parent = card
	local textLimit = Instance.new("UITextSizeConstraint")
	textLimit.MaxTextSize = 26
	textLimit.Parent = text

	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.new(0, 12, 1, -13)
	bar.Size = UDim2.new(1, -24, 0, 8)
	bar.BackgroundColor3 = Color3.fromRGB(60, 50, 10)
	bar.BackgroundTransparency = 0.7
	bar.BorderSizePixel = 0
	bar.Parent = card
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = bar
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(30, 160, 80)
	fill.BorderSizePixel = 0
	fill.Parent = bar
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	-- Хрестик ховає підказку до кінця цього відвідування гри
	local hidden = false
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -6, 0, 6)
	close.Size = UDim2.fromOffset(44, 44)
	close.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	close.BackgroundTransparency = 0.2
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Font = Enum.Font.GothamBold
	close.TextSize = 20
	close.Text = "✕"
	close.Parent = card
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(1, 0)
	closeCorner.Parent = close
	close.Activated:Connect(function()
		hidden = true
	end)

	-- Стрілка: жовтий промінь від гравця до найближчої звичайної доріжки й напис над нею
	local beam, from, to, marker

	local function clearArrow()
		if beam then
			beam:Destroy()
		end
		if from then
			from:Destroy()
		end
		if to then
			to:Destroy()
		end
		if marker then
			marker:Destroy()
		end
		beam, from, to, marker = nil, nil, nil, nil
	end

	local function nearestTreadmill(position)
		local map = workspace:FindFirstChild("Map")
		local folder = map and map:FindFirstChild("Treadmills")
		local best, bestDist
		for _, model in (folder and folder:GetChildren() or {}) do
			local belt = model:FindFirstChild("Belt")
			if belt and model:GetAttribute("World") == nil then
				local dist = (belt.Position - position).Magnitude
				if not bestDist or dist < bestDist then
					best, bestDist = belt, dist
				end
			end
		end
		return best
	end

	local function pointArrow(root)
		local belt = nearestTreadmill(root.Position)
		if not belt then
			clearArrow()
			return
		end
		if beam and from and from.Parent == root and to and to.Parent == belt then
			return
		end
		clearArrow()
		from = Instance.new("Attachment")
		from.Name = "TutorialFrom"
		from.Position = Vector3.new(0, -2, 0)
		from.Parent = root
		to = Instance.new("Attachment")
		to.Name = "TutorialTo"
		to.Position = Vector3.new(0, 1.5, 0)
		to.Parent = belt
		beam = Instance.new("Beam")
		beam.Name = "TutorialArrow"
		beam.Attachment0 = from
		beam.Attachment1 = to
		beam.Width0 = 1.4
		beam.Width1 = 2.2
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 230, 60))
		beam.Transparency = NumberSequence.new(0.2)
		beam.Parent = belt
		marker = Instance.new("BillboardGui")
		marker.Name = "TutorialMarker"
		marker.Adornee = belt
		marker.Size = UDim2.fromScale(13, 3.2)
		marker.StudsOffset = Vector3.new(0, 10, 0)
		marker.AlwaysOnTop = true
		marker.ResetOnSpawn = false
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(255, 230, 60)
		label.TextStrokeTransparency = 0
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.Text = "⬇ STAND HERE ⬇"
		label.Parent = marker
		marker.Parent = player:WaitForChild("PlayerGui")
	end

	local RUN_HINT = "🏃 Run forward and escape the tornado! Smash the crates!"

	task.spawn(function()
		while true do
			local step = player:GetAttribute("TutorialStep")
			if step == 0 then
				break -- навчання пройдено або гравець не новачок
			end
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local message
			local wantArrow, wantBar = false, false
			if step and root and not hidden then
				local tornado = workspace:FindFirstChild("Tornado")
				local racing = tornado ~= nil
					and tornado:FindFirstChild("Core") ~= nil
					and root.Position.Z > Config.START_Z - 150
				if step == 4 then
					message = "🛒 Spend cups 🏆 on trails and pets in the shop! Train more to run faster"
				elseif racing then
					message = RUN_HINT
				elseif step == 1 then
					message = "👟 Run to a treadmill and stand on it!"
					wantArrow = true
				elseif step == 2 then
					message = "⚡ Well done! Stay here: your speed grows by itself"
					wantBar = true
				elseif player:GetAttribute("OnTreadmill") then
					message = "🌪️ Now you are faster! Step off and wait for the race"
				else
					message = "🌪️ Wait for the race. When it starts, run from the tornado to the finish 🏁"
				end
			end
			if message then
				text.Text = message
				bar.Visible = wantBar
				fill.Size = UDim2.fromScale(player:GetAttribute("TutorialProgress") or 0, 1)
				card.Visible = true
			else
				card.Visible = false
			end
			if wantArrow then
				pointArrow(root)
			else
				clearArrow()
			end
			task.wait(0.25)
		end
		clearArrow()
		card:Destroy()
	end)
end

----------------------------------------------------------------------
-- Смужка забігу (де торнадо, де ти, де фініш) і великий відлік перед стартом
----------------------------------------------------------------------
do
	local bar = Instance.new("Frame")
	bar.Name = "RaceBar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.4, 0, 0, 150)
	bar.Size = UDim2.new(0.38, 0, 0, 10)
	bar.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	bar.BackgroundTransparency = 0.3
	bar.BorderSizePixel = 0
	bar.Visible = false
	bar.Parent = gui
	onLayout(function(small)
		if small then
			placeOnTop(bar, 36, 6)
		else
			bar.Parent = gui
			bar.Position = UDim2.new(0.4, 0, 0, 150)
			bar.Size = UDim2.new(0.38, 0, 0, 10)
		end
	end)
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(1, 0)
	barCorner.Parent = bar

	local function marker(name, icon)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0, 0.5)
		l.Size = UDim2.fromOffset(26, 26)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextSize = 22
		l.Text = icon
		l.Parent = bar
		return l
	end
	local finishMark = marker("Finish", "🏁")
	finishMark.Position = UDim2.fromScale(1, 0.5)
	local tornadoMark = marker("Tornado", "🌪️")
	local meMark = marker("Me", "🏃")
	meMark.ZIndex = 2
	-- Прапорець: докуди гравець добігав найдалі. Хто вже втікав, тому він не потрібен.
	local bestMark = marker("Best", "🚩")
	bestMark.Visible = false

	local function along(z)
		return math.clamp((z - Config.START_Z) / Config.TRACK_LENGTH, 0, 1)
	end
	RunService.Heartbeat:Connect(function()
		local tornado = workspace:FindFirstChild("Tornado")
		local core = tornado and tornado:FindFirstChild("Core")
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if core and root and root.Position.Z > Config.START_Z - 150 then
			tornadoMark.Position = UDim2.fromScale(along(core.Position.Z + Config.TORNADO_RADIUS), 0.5)
			meMark.Position = UDim2.fromScale(along(root.Position.Z), 0.5)
			local best = player:GetAttribute("BestMeters") or 0
			bestMark.Visible = best > 0 and best < Config.TRACK_LENGTH
			bestMark.Position = UDim2.fromScale(along(Config.START_Z + best), 0.5)
			bar.Visible = true
		elseif bar.Visible then
			bar.Visible = false
		end
	end)

	local count = Instance.new("TextLabel")
	count.Name = "Countdown"
	count.AnchorPoint = Vector2.new(0.5, 0.5)
	count.Position = UDim2.fromScale(0.5, 0.45)
	count.Size = UDim2.fromOffset(420, 130)
	count.BackgroundTransparency = 1
	count.TextColor3 = Color3.fromRGB(255, 230, 60)
	count.TextStrokeTransparency = 0
	count.Font = Enum.Font.GothamBlack
	count.TextScaled = true
	count.Visible = false
	count.Parent = gui
	onLayout(function(small)
		count.Size = if small then UDim2.fromOffset(260, 76) else UDim2.fromOffset(420, 130)
	end)

	local token = 0
	local counting = false
	local function flash(text, seconds)
		token += 1
		local my = token
		count.Text = text
		count.Visible = true
		task.delay(seconds, function()
			if my == token then
				count.Visible = false
			end
		end)
	end
	local lastMoment
	local function onPhase()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local inRace = root ~= nil and root.Position.Z > Config.START_Z - 150
		local phase = status:GetAttribute("Phase")
		local seconds = status:GetAttribute("Seconds")
		local moment = ("%s %s"):format(tostring(phase), tostring(seconds))
		if moment == lastMoment then
			return
		end
		lastMoment = moment
		if phase == "countdown" and inRace then
			counting = true
			flash(tostring(seconds), 0.95)
		elseif counting and phase == "race" then
			counting = false
			flash("RUN!", 1.1)
		end
	end
	status:GetAttributeChangedSignal("Phase"):Connect(onPhase)
	status:GetAttributeChangedSignal("Seconds"):Connect(onPhase)
end

----------------------------------------------------------------------
-- Тренування в ритм: смужка з бігунком на біговій доріжці. Тисни E або кнопку, коли бігунок
-- у зеленій зоні: комбо росте й множить приріст швидкості. Удари рахує сервер за своїм часом.
----------------------------------------------------------------------
do
	local UserInputService = game:GetService("UserInputService")
	local trainHit = remotes:WaitForChild("TrainHit")
	local PERIOD, WINDOW = Config.BEAT_PERIOD, Config.BEAT_WINDOW
	local ZONE_AT = 0.78 -- де на смужці мить удару
	local GREEN = Color3.fromRGB(60, 200, 100)
	local GOLD = Color3.fromRGB(255, 215, 60)

	local box = Instance.new("Frame")
	box.Name = "Rhythm"
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.new(0.5, 0, 1, -82)
	box.Size = UDim2.fromOffset(380, 78)
	box.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	box.BackgroundTransparency = 0.2
	box.Visible = false
	box.Parent = gui
	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 14)
	boxCorner.Parent = box

	local function line(name, y, height, color)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.Position = UDim2.new(0, 12, 0, y)
		l.Size = UDim2.new(1, -128, 0, height)
		l.BackgroundTransparency = 1
		l.TextColor3 = color
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = box
		return l
	end
	local keyboard = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
	local caption = line("Caption", 5, 18, Color3.new(1, 1, 1))
	caption.Text = if keyboard then "Press E in the green zone" else "Press the button in the green zone"
	local combo = line("Combo", 25, 20, GOLD)

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Position = UDim2.new(0, 12, 1, -24)
	track.Size = UDim2.new(1, -128, 0, 14)
	track.BackgroundColor3 = Color3.fromRGB(70, 70, 95)
	track.BorderSizePixel = 0
	track.Parent = box
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track
	local zone = Instance.new("Frame")
	zone.Name = "Zone"
	zone.AnchorPoint = Vector2.new(0.5, 0)
	zone.Position = UDim2.fromScale(ZONE_AT, 0)
	zone.Size = UDim2.fromScale(WINDOW / PERIOD * 2, 1)
	zone.BackgroundColor3 = GREEN
	zone.BorderSizePixel = 0
	zone.Parent = track
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(0, 0.5)
	knob.Size = UDim2.fromOffset(10, 24)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BorderSizePixel = 0
	knob.ZIndex = 2
	knob.Parent = track

	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.AnchorPoint = Vector2.new(1, 0.5)
	hit.Position = UDim2.new(1, -8, 0.5, 0)
	hit.Size = UDim2.fromOffset(100, 62)
	hit.BackgroundColor3 = GOLD
	hit.TextColor3 = Color3.fromRGB(30, 30, 40)
	hit.Font = Enum.Font.GothamBold
	hit.TextSize = 20
	hit.Text = "PRESS!"
	hit.Parent = box
	local hitCorner = Instance.new("UICorner")
	hitCorner.CornerRadius = UDim.new(0, 12)
	hitCorner.Parent = hit
	-- На телефоні кнопка велика й стоїть окремо праворуч від смужки, під великим пальцем
	onLayout(function(small)
		box.Size = if small then UDim2.fromOffset(270, 70) else UDim2.fromOffset(380, 78)
		local gap = if small then -24 else -128
		caption.Size = UDim2.new(1, gap, 0, 18)
		combo.Size = UDim2.new(1, gap, 0, 20)
		track.Size = UDim2.new(1, gap, 0, 14)
		hit.AnchorPoint = if small then Vector2.new(0, 1) else Vector2.new(1, 0.5)
		hit.Position = if small then UDim2.new(1, 10, 1, 0) else UDim2.new(1, -8, 0.5, 0)
		hit.Size = if small then UDim2.fromOffset(84, 84) else UDim2.fromOffset(100, 62)
	end)

	local function press()
		if not box.Visible then
			return
		end
		trainHit:FireServer()
		-- Одразу показуємо, влучив чи ні. Остаточно комбо рахує сервер.
		local now = workspace:GetServerTimeNow()
		local beat = math.floor(now / PERIOD + 0.5)
		local good = math.abs(now - beat * PERIOD) <= WINDOW
		zone.BackgroundColor3 = if good then Color3.fromRGB(170, 255, 190) else Color3.fromRGB(230, 70, 70)
		task.delay(0.25, function()
			zone.BackgroundColor3 = GREEN
		end)
	end
	hit.Activated:Connect(press)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.E then
			press()
		end
	end)

	local function refreshCombo()
		local level = player:GetAttribute("Combo") or 0
		combo.Text = ("Combo x%.1f"):format(1 + Config.COMBO_BONUS * level)
		combo.TextColor3 = if level > 0 then GOLD else Color3.fromRGB(170, 170, 185)
	end
	player:GetAttributeChangedSignal("Combo"):Connect(refreshCombo)
	refreshCombo()

	RunService.Heartbeat:Connect(function()
		-- Поки новачок ще вчиться ставати на доріжку, смужку не показуємо
		local step = player:GetAttribute("TutorialStep")
		local show = player:GetAttribute("Training") == true and step ~= 1 and step ~= 2
		if show ~= box.Visible then
			box.Visible = show
		end
		if not show then
			return
		end
		local tutorial = gui:FindFirstChild("Tutorial")
		local base = if phone then -40 else -82
		box.Position = UDim2.new(0.5, if phone then -20 else 0, 1, if tutorial and tutorial.Visible then base - (if phone then 62 else 84) else base)
		local phase = (workspace:GetServerTimeNow() / PERIOD) % 1 -- 0 саме в мить удару
		knob.Position = UDim2.fromScale((phase + ZONE_AT) % 1, 0.5)
	end)
end

----------------------------------------------------------------------
-- Щоденні завдання: кнопка під магазином відкриває список із прогресом (атрибут Quests від сервера)
----------------------------------------------------------------------
do
	local HttpService = game:GetService("HttpService")

	local button = Instance.new("TextButton")
	button.Name = "QuestsButton"
	button.AnchorPoint = Vector2.new(0, 0.5)
	button.Position = UDim2.new(0, 12, 0.5, 46)
	button.Size = UDim2.fromOffset(150, 40)
	button.BackgroundColor3 = Color3.fromRGB(60, 170, 110)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 15
	button.Text = "📋 Quests"
	button.Parent = gui
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 10)
	buttonCorner.Parent = button

	local panel = Instance.new("Frame")
	panel.Name = "QuestsPanel"
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, 172, 0.5, 46)
	panel.Size = UDim2.fromOffset(350, 176)
	panel.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	panel.BackgroundTransparency = 0.12
	panel.Visible = false
	panel.Parent = gui
	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 12)
	panelCorner.Parent = panel

	local function text(name, y, height, color)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.Position = UDim2.new(0, 12, 0, y)
		l.Size = UDim2.new(1, -24, 0, height)
		l.BackgroundTransparency = 1
		l.TextColor3 = color
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = panel
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 17
		limit.Parent = l
		return l
	end
	local title = text("Title", 8, 22, Color3.fromRGB(255, 215, 60))
	title.Text = ("Today's quests · %d 🏆 for each"):format(Config.QUEST_REWARD)

	local rows = {}
	for i = 1, 3 do
		local y = 38 + (i - 1) * 45
		local label = text("Quest" .. i, y, 22, Color3.new(1, 1, 1))
		local back = Instance.new("Frame")
		back.Name = "Bar" .. i
		back.Position = UDim2.new(0, 12, 0, y + 26)
		back.Size = UDim2.new(1, -24, 0, 8)
		back.BackgroundColor3 = Color3.fromRGB(70, 70, 95)
		back.BorderSizePixel = 0
		back.Parent = panel
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.Size = UDim2.fromScale(0, 1)
		fill.BackgroundColor3 = Color3.fromRGB(60, 200, 100)
		fill.BorderSizePixel = 0
		fill.Parent = back
		rows[i] = { label = label, fill = fill }
	end

	local function render()
		local raw = player:GetAttribute("Quests")
		if type(raw) ~= "string" then
			return
		end
		local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
		if not ok or type(list) ~= "table" then
			return
		end
		local done = 0
		for i, row in rows do
			local q = list[i]
			if q then
				if q.done then
					done += 1
				end
				row.label.Text = ("%s %s  ·  %d/%d"):format(if q.done then "✅" else "▫️", q.text, q.progress, q.goal)
				row.fill.Size = UDim2.fromScale(math.clamp(q.progress / q.goal, 0, 1), 1)
			end
		end
		button.Text = (if phone then "📋 %d/%d" else "📋 Quests %d/%d"):format(done, #rows)
	end
	player:GetAttributeChangedSignal("Quests"):Connect(render)

	-- На телефоні кнопка маленька й стоїть угорі, а список менший і відкривається під нею
	local shrink = Instance.new("UIScale")
	shrink.Parent = panel
	onLayout(function(small)
		local anchor = Vector2.new(0, if small then 0 else 0.5)
		button.AnchorPoint = anchor
		button.Position = if small then UDim2.fromOffset(66, 6) else UDim2.new(0, 12, 0.5, 46)
		button.Size = if small then UDim2.fromOffset(70, 40) else UDim2.fromOffset(150, 40)
		panel.AnchorPoint = anchor
		panel.Position = if small then UDim2.fromOffset(12, 52) else UDim2.new(0, 172, 0.5, 46)
		shrink.Scale = if small then 0.8 else 1
		render()
	end)

	local opened = 0
	button.Activated:Connect(function()
		panel.Visible = not panel.Visible
		opened += 1
		local my = opened
		task.delay(6, function()
			if phone and my == opened then
				panel.Visible = false -- на телефоні список закривається сам
			end
		end)
	end)
	player:GetAttributeChangedSignal("PhoneRace"):Connect(function()
		local racing = player:GetAttribute("PhoneRace") == true
		button.Visible = not racing
		if racing then
			panel.Visible = false
		end
	end)
end

-- HUD: статус раунду, швидкість, відстань до торнадо, тряска камери, відкидання, підказка новачку
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local status = ReplicatedStorage:WaitForChild("Status")
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local FINISH_Z = Config.START_Z + Config.TRACK_LENGTH

local gui = Instance.new("ScreenGui")
gui.Name = "TornadoHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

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
	local speed = leaderstats:WaitForChild("Швидкість")
	local cups = leaderstats:WaitForChild("Кубки")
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
		speedLabel.Text = text
	end
	speed.Changed:Connect(refresh)
	cups.Changed:Connect(refresh)
	rebirths.Changed:Connect(refresh)
	player:GetAttributeChangedSignal("TrailBoost"):Connect(refresh)
	player:GetAttributeChangedSignal("GainMult"):Connect(refresh)
	refresh()
end)

-- Сповіщення
local toastToken = 0
remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text, color)
	toastToken += 1
	local my = toastToken
	toast.Text = text
	toast.TextColor3 = color or Color3.new(1, 1, 1)
	toast.Visible = true
	task.delay(2.5, function()
		if my == toastToken then
			toast.Visible = false
		end
	end)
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
		dangerLabel.Text = ("🌪️ позаду: %d м  ·  🏁 до фінішу: %d м"):format(
			math.max(0, math.floor(gap)),
			math.max(0, math.floor(left))
		)
		local danger = math.clamp(1 - gap / 150, 0, 1)
		dangerLabel.BackgroundColor3 = calm:Lerp(alarm, danger)
		if danger > 0.3 then
			local m = (danger - 0.3) * 0.6
			camera.CFrame = camera.CFrame * CFrame.new((math.random() - 0.5) * m, (math.random() - 0.5) * m, 0)
		end
	else
		dangerLabel.Visible = false
	end
end)

----------------------------------------------------------------------
-- Підказка новачку. Крок веде сервер (атрибут TutorialStep: 1 — іди на доріжку, 2 — тренуйся,
-- 3 — тікай у забігу, 4 — магазин, 0 — пройдено). Тут лише картка з текстом і стрілка до доріжки.
----------------------------------------------------------------------
do
	local UserInputService = game:GetService("UserInputService")

	local card = Instance.new("Frame")
	card.Name = "Tutorial"
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -82)
	card.Size = UDim2.new(0.56, 0, 0, 76)
	card.BackgroundColor3 = Color3.fromRGB(255, 214, 64)
	card.Visible = false
	card.Parent = gui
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
	text.Size = UDim2.new(1, -56, 1, -22)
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
	close.Size = UDim2.fromOffset(34, 34)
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
		label.Text = "⬇ СТАНЬ СЮДИ ⬇"
		label.Parent = marker
		marker.Parent = player:WaitForChild("PlayerGui")
	end

	local keyboard = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
	local RUN_HINT = if keyboard
		then "🏃 Біжи вперед і тікай від торнадо! Пробіл — стрибок через перешкоди"
		else "🏃 Біжи вперед і тікай від торнадо! Перестрибуй перешкоди"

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
					message = "🛒 За кубки 🏆 купуй сліди й улюбленців у магазині! Більше тренуйся — швидше бігатимеш"
				elseif racing then
					message = RUN_HINT
				elseif step == 1 then
					message = "👟 Біжи до бігової доріжки і стань на неї!"
					wantArrow = true
				elseif step == 2 then
					message = "⚡ Молодець! Стій тут — швидкість росте сама"
					wantBar = true
				elseif player:GetAttribute("OnTreadmill") then
					message = "🌪️ Тепер ти швидший! Зійди з доріжки й чекай забігу"
				else
					message = "🌪️ Чекай забігу. Коли почнеться — тікай від торнадо до фінішу 🏁"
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

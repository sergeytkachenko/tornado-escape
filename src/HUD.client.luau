-- HUD: статус раунду, швидкість, відстань до торнадо, тряска камери, відкидання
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
local toast = makeLabel("Toast", UDim2.new(0.5, 0, 0.32, 0), UDim2.new(0.5, 0, 0, 50))
toast.BackgroundTransparency = 1
toast.TextStrokeTransparency = 0
toast.Visible = false

-- Статус раунду
statusLabel.Text = status.Value
status.Changed:Connect(function()
	statusLabel.Text = status.Value
end)

-- Швидкість
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats")
	local speed = leaderstats:WaitForChild("Швидкість")
	local cups = leaderstats:WaitForChild("Кубки")
	local totalCups = player:WaitForChild("TotalCups")
	local function refresh()
		local boost = player:GetAttribute("TrailBoost") or 0
		local ws = math.min(
			Config.MAX_WALKSPEED,
			Config.BASE_WALKSPEED + speed.Value * Config.SPEED_TO_WALKSPEED + boost
		)
		local mult = 1 + totalCups.Value * Config.CUP_MULT_BONUS
		speedLabel.Text = ("⚡ %d  ·  🏃 %d  ·  🏆 %d  ·  x%.2f"):format(speed.Value, math.floor(ws), cups.Value, mult)
	end
	speed.Changed:Connect(refresh)
	cups.Changed:Connect(refresh)
	totalCups.Changed:Connect(refresh)
	player:GetAttributeChangedSignal("TrailBoost"):Connect(refresh)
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

-- Відстань до торнадо + тряска камери
local calm = Color3.fromRGB(20, 20, 30)
local alarm = Color3.fromRGB(200, 30, 30)
RunService:BindToRenderStep("TornadoHUD", Enum.RenderPriority.Camera.Value + 1, function()
	local tornado = workspace:FindFirstChild("Tornado")
	local core = tornado and tornado:FindFirstChild("Core")
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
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

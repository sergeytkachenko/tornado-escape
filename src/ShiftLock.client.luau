-- ShiftLock: власний Shift Lock. Вмикається клавішею Shift або кнопкою на екрані.
-- Камера стає за плечем, миша керує поворотом, персонаж дивиться туди ж, куди камера.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local OFFSET = Vector3.new(1.75, 0.25, 0)

local gui = Instance.new("ScreenGui")
gui.Name = "ShiftLockGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "ShiftLockButton"
button.AnchorPoint = Vector2.new(1, 0.5)
button.Position = UDim2.new(1, -12, 0.5, 0)
button.Size = UDim2.fromOffset(128, 40)
button.BackgroundTransparency = 0.35
button.Font = Enum.Font.GothamBold
button.TextSize = 15
button.TextColor3 = Color3.new(1, 1, 1)
button.AutoButtonColor = true
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = button
button.Parent = gui

-- На телефоні кнопка лише займала б місце: Shift Lock потрібен для мишки
local function hideOnPhone()
	local height = gui.AbsoluteSize.Y
	button.Visible = not (height > 0 and height < Config.PHONE_HEIGHT)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(hideOnPhone)
hideOnPhone()

local locked = false

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function refresh()
	button.Text = locked and "🔒 Shift Lock: ON" or "🔓 Shift Lock: OFF"
	button.BackgroundColor3 = locked and Color3.fromRGB(40, 120, 220) or Color3.fromRGB(20, 20, 30)
	local hum = getHumanoid()
	if hum then
		hum.AutoRotate = not locked
		hum.CameraOffset = locked and OFFSET or Vector3.zero
	end
	if not locked then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end

local function toggle()
	locked = not locked
	refresh()
end

button.Activated:Connect(toggle)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
		toggle()
	end
end)

player.CharacterAdded:Connect(function(char)
	char:WaitForChild("Humanoid")
	refresh()
end)

-- Після оновлення камери: тримаємо мишу по центру й повертаємо персонажа за камерою
RunService:BindToRenderStep("CustomShiftLock", Enum.RenderPriority.Camera.Value + 2, function()
	if not locked then
		return
	end
	-- Поки відкритий магазин чи альбом, миша вільна, щоб можна було натискати кнопки
	for _, name in { "ShopGui", "StickersGui" } do
		local window = player.PlayerGui:FindFirstChild(name)
		local windowPanel = window and window:FindFirstChild("Panel")
		if windowPanel and windowPanel.Visible then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			return
		end
	end
	if UserInputService.MouseEnabled then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or hum.PlatformStand then
		return
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 0.01 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
	end
end)

refresh()

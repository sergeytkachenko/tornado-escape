-- Fly: політ для адміна. Вмикається командою /fly (сервер ставить прапорець AdminFly).
-- Керування: WASD летить туди, куди дивиться камера, Пробіл угору, Ctrl униз.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local mover
local gyro

local function getParts()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return hum, root
end

local function stop()
	if mover then
		mover:Destroy()
		mover = nil
	end
	if gyro then
		gyro:Destroy()
		gyro = nil
	end
	local hum = getParts()
	if hum then
		hum.PlatformStand = false
	end
end

local function start()
	stop()
	local hum, root = getParts()
	if not hum or not root or hum.Health <= 0 then
		return
	end
	hum.PlatformStand = true
	mover = Instance.new("BodyVelocity")
	mover.Name = "FlyVelocity"
	mover.MaxForce = Vector3.new(1000000, 1000000, 1000000)
	mover.Velocity = Vector3.zero
	mover.Parent = root
	gyro = Instance.new("BodyGyro")
	gyro.Name = "FlyGyro"
	gyro.MaxTorque = Vector3.new(1000000, 1000000, 1000000)
	gyro.P = 20000
	gyro.CFrame = root.CFrame
	gyro.Parent = root
end

local function sync()
	if player:GetAttribute("AdminFly") then
		start()
	else
		stop()
	end
end

player:GetAttributeChangedSignal("AdminFly"):Connect(sync)

player.CharacterAdded:Connect(function(char)
	mover = nil
	gyro = nil
	char:WaitForChild("HumanoidRootPart")
	char:WaitForChild("Humanoid")
	task.wait(0.5)
	sync()
end)

local function axis(positive, negative)
	local value = 0
	if UserInputService:IsKeyDown(positive) then
		value += 1
	end
	if UserInputService:IsKeyDown(negative) then
		value -= 1
	end
	return value
end

RunService.RenderStepped:Connect(function()
	if not mover or not mover.Parent then
		return
	end
	local hum = getParts()
	local camera = workspace.CurrentCamera
	if not hum or not camera then
		return
	end

	local look = camera.CFrame.LookVector
	local right = camera.CFrame.RightVector
	local forward, side, up = 0, 0, 0
	if not UserInputService:GetFocusedTextBox() then
		forward = axis(Enum.KeyCode.W, Enum.KeyCode.S)
		side = axis(Enum.KeyCode.D, Enum.KeyCode.A)
		up = axis(Enum.KeyCode.Space, Enum.KeyCode.LeftControl)
	end
	-- На телефоні клавіш немає, тому беремо напрямок із джойстика
	if forward == 0 and side == 0 then
		local move = hum.MoveDirection
		if move.Magnitude > 0.1 then
			forward = move:Dot(look)
			side = move:Dot(right)
		end
	end

	local direction = look * forward + right * side + Vector3.yAxis * up
	if direction.Magnitude > 1 then
		direction = direction.Unit
	end
	mover.Velocity = direction * math.max(80, hum.WalkSpeed)

	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 0.01 then
		gyro.CFrame = CFrame.lookAt(Vector3.zero, flat)
	end
end)

sync()

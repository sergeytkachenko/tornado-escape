-- Trampoline: батути в лобі підкидають гравця вгору. Швидкості й кубків вони не дають.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local player = Players.LocalPlayer
local folder = workspace:WaitForChild("Map"):WaitForChild("Landmarks"):WaitForChild("Trampolines")

local nextBounce = 0 -- не раніше цього часу можна підкинути знову

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now < nextBounce then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or hum.PlatformStand then
		return
	end
	local pos, velocity = root.Position, root.AssemblyLinearVelocity
	-- Лише коли гравець стоїть на батуті або падає на нього, а не злітає
	if pos.Y > 6.5 or velocity.Y > 5 then
		return
	end
	for _, pad in folder:GetChildren() do
		if pad:IsA("BasePart") then
			local dx, dz = pos.X - pad.Position.X, pos.Z - pad.Position.Z
			local radius = pad.Size.Y / 2 -- циліндр лежить боком, тож його ширина в Y
			if dx * dx + dz * dz < radius * radius then
				nextBounce = now + 0.3
				hum:ChangeState(Enum.HumanoidStateType.Freefall)
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, Config.TRAMPOLINE_JUMP, velocity.Z)
				return
			end
		end
	end
end)

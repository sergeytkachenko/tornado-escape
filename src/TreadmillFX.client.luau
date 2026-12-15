-- TreadmillFX: рухає смужки на стрічках бігових доріжок і вмикає анімацію бігу,
-- коли гравець стоїть на доріжці (іти самому не треба).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local folder = workspace:WaitForChild("Map"):WaitForChild("Treadmills")
task.wait(2) -- даємо доріжкам повністю завантажитись

local list = {}
for _, model in folder:GetChildren() do
	local belt = model:FindFirstChild("Belt")
	if belt then
		local stripes = {}
		for _, child in model:GetChildren() do
			if child.Name == "Stripe" then
				table.insert(stripes, child)
			end
		end
		table.insert(list, { belt = belt, stripes = stripes, offset = 0 })
	end
end

-- Анімація бігу на місці
local runTrack
local trackCharacter

local function getRunTrack(char, hum)
	if trackCharacter == char then
		return runTrack
	end
	trackCharacter = char
	runTrack = nil
	local animate = char:FindFirstChild("Animate")
	local runFolder = animate and animate:FindFirstChild("run")
	local animation = runFolder and runFolder:FindFirstChildOfClass("Animation")
	local animator = hum:FindFirstChildOfClass("Animator")
	if animation and animator then
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			track.Looped = true
			track.Priority = Enum.AnimationPriority.Movement
			runTrack = track
		end
	end
	return runTrack
end

RunService.RenderStepped:Connect(function(dt)
	-- Смужки на стрічках
	for _, tm in list do
		local speed = tm.belt:GetAttribute("BeltSpeed") or 0
		if speed ~= 0 then
			local length = tm.belt.Size.Z
			tm.offset = (tm.offset - speed * dt) % length
			local bp = tm.belt.Position
			for _, stripe in tm.stripes do
				local phase = stripe:GetAttribute("Phase") or 0
				local z = bp.Z - length / 2 + ((phase + tm.offset) % length)
				stripe.CFrame = CFrame.new(bp.X, bp.Y + 0.22, z)
			end
		end
	end

	-- Біг на місці, поки гравець стоїть на доріжці
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local track = getRunTrack(char, hum)
	if not track then
		return
	end
	local shouldRun = player:GetAttribute("OnTreadmill") == true
		and hum.Health > 0
		and hum.MoveDirection.Magnitude < 0.1
	if shouldRun and not track.IsPlaying then
		track:Play(0.2)
	elseif not shouldRun and track.IsPlaying then
		track:Stop(0.2)
	end
end)

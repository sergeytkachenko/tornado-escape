-- Ghost: привид найкращого забігу. Напівпрозора фігурка біжить так швидко, як гравець у свою найшвидшу втечу.
-- Її бачить лише сам гравець. Час рекорду дає сервер в атрибуті BestTime.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local status = ReplicatedStorage:WaitForChild("Status")
local player = Players.LocalPlayer

local FROM_Z = Config.START_Z + 8
local TO_Z = Config.START_Z + Config.TRACK_LENGTH
local LANE_X = 20 -- між ботом і смугою прискорювачів, щоб їх не затуляти
local BODY_Y = 3.1 -- висота тулуба, коли ноги стоять на дорозі
local COLOR = Color3.fromRGB(150, 225, 255)

local function makeGhost(best)
	local model = Instance.new("Model")
	model.Name = "BestGhost"
	local parts = {}
	for _, piece in {
		{ Vector3.new(2.4, 2.2, 1.4), CFrame.new() }, -- тулуб
		{ Vector3.new(2, 2, 2), CFrame.new(0, 2.1, 0) }, -- голова
		{ Vector3.new(1, 2, 1), CFrame.new(-0.65, -2.1, 0) },
		{ Vector3.new(1, 2, 1), CFrame.new(0.65, -2.1, 0) },
		{ Vector3.new(0.7, 2, 0.7), CFrame.new(-1.55, 0, 0) },
		{ Vector3.new(0.7, 2, 0.7), CFrame.new(1.55, 0, 0) },
	} do
		local p = Instance.new("Part")
		p.Size = piece[1]
		p.Color = COLOR
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 0.55
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = model
		table.insert(parts, { part = p, offset = piece[2] })
	end

	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(8, 3)
	sign.StudsOffset = Vector3.new(0, 3, 0)
	sign.MaxDistance = 500
	sign.LightInfluence = 0
	sign.Parent = parts[2].part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = COLOR
	label.TextStrokeTransparency = 0.4
	label.Text = ("⭐ %.1f"):format(best)
	label.Parent = sign

	model.Parent = workspace
	return model, parts
end

local model, parts
local startedAt, best = 0, 0

RunService.RenderStepped:Connect(function()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local racing = root ~= nil
		and root.Position.Z > Config.START_Z - 150
		and status:GetAttribute("Phase") == "race"
	if not racing then
		if model then
			model:Destroy()
			model, parts = nil, nil
		end
		startedAt = 0
		return
	end
	if startedAt == 0 then
		-- Час рекорду беремо на старті: новий рекорд на фініші цього привида вже не міняє
		startedAt = os.clock()
		best = player:GetAttribute("BestTime") or 0
		if best > 0 then
			model, parts = makeGhost(best)
		end
	end
	if not parts then
		return
	end
	local t = os.clock() - startedAt
	local done = math.min(1, t / best)
	local running = done < 1
	local bob = if running then math.abs(math.sin(t * 9)) * 0.5 else 0
	local body = CFrame.new(LANE_X, BODY_Y + bob, FROM_Z + (TO_Z - FROM_Z) * done)
		* CFrame.Angles(if running then math.rad(12) else 0, 0, 0)
	for _, piece in parts do
		piece.part.CFrame = body * piece.offset
	end
end)

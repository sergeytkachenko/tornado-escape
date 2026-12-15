-- GameManager: карта, торнадо, раунди, статистика, збереження
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local START_Z = Config.START_Z
local FINISH_Z = START_Z + Config.TRACK_LENGTH
local W = Config.TRACK_WIDTH
local GROUND_W = Config.GROUND_WIDTH
local LOBBY = Config.LOBBY_SIZE
local HALF_LOBBY = LOBBY / 2
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- ставить циліндр вертикально

----------------------------------------------------------------------
-- Спільний стан і RemoteEvents
----------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end

local flungEvent = remote("Flung")
local notifyEvent = remote("Notify")
local roundStartEvent = remote("RoundStart")

local shopRemote = Instance.new("RemoteFunction")
shopRemote.Name = "Shop"
shopRemote.Parent = remotes

local status = Instance.new("StringValue")
status.Name = "Status"
status.Value = "Завантаження..."
status.Parent = ReplicatedStorage

local levelValue = Instance.new("IntValue")
levelValue.Name = "Level"
levelValue.Value = 1
levelValue.Parent = ReplicatedStorage

----------------------------------------------------------------------
-- Освітлення: похмуре небо
----------------------------------------------------------------------
Lighting.ClockTime = 16.5
Lighting.Brightness = 1.5
Lighting.OutdoorAmbient = Color3.fromRGB(110, 110, 120)
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.3
atmosphere.Haze = 2
atmosphere.Color = Color3.fromRGB(150, 150, 160)
atmosphere.Decay = Color3.fromRGB(90, 90, 100)
atmosphere.Parent = Lighting

----------------------------------------------------------------------
-- Карта
----------------------------------------------------------------------
local map = Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent or map
	return p
end

local function billboard(text, position, sizeStuds)
	local anchor = part({
		Name = "Sign",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(position),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(sizeStuds.X, sizeStuds.Y)
	bb.LightInfluence = 0
	bb.MaxDistance = 600
	bb.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = bb
	return anchor
end

local TRUNK_COLOR = Color3.fromRGB(92, 64, 40)
local LEAF_COLORS = {
	Color3.fromRGB(58, 125, 52),
	Color3.fromRGB(72, 140, 60),
	Color3.fromRGB(46, 105, 48),
}

local function makeTree(x, z, rng, parent)
	local h = rng:NextNumber(9, 15)
	local trunk = part({
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, 2.5, 2.5),
		CFrame = CFrame.new(x, h / 2, z) * UPRIGHT,
		Color = TRUNK_COLOR,
		Material = Enum.Material.Wood,
	}, parent)
	local c = rng:NextNumber(11, 17)
	local crown = part({
		Name = "Crown",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(c, c, c),
		CFrame = CFrame.new(x, h + c * 0.3, z),
		Color = LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)],
		Material = Enum.Material.Grass,
	}, parent)
	return { trunk, crown }
end

-- Лобі
part({
	Name = "Lobby",
	Size = Vector3.new(LOBBY, 4, LOBBY),
	CFrame = CFrame.new(0, -2, 0),
	Color = Color3.fromRGB(86, 160, 72),
	Material = Enum.Material.Grass,
})

local spawnLocation = Instance.new("SpawnLocation")
spawnLocation.Anchored = true
spawnLocation.Size = Vector3.new(16, 1, 16)
spawnLocation.CFrame = CFrame.new(0, 0.5, 0)
spawnLocation.Neutral = true
spawnLocation.Duration = 0
spawnLocation.Color = Color3.fromRGB(80, 170, 255)
spawnLocation.Material = Enum.Material.Neon
spawnLocation.TopSurface = Enum.SurfaceType.Smooth
spawnLocation.Parent = map

for _, wall in {
	{ Vector3.new(LOBBY, 60, 2), Vector3.new(0, 30, HALF_LOBBY + 1) },
	{ Vector3.new(LOBBY, 60, 2), Vector3.new(0, 30, -HALF_LOBBY - 1) },
	{ Vector3.new(2, 60, LOBBY), Vector3.new(HALF_LOBBY + 1, 30, 0) },
	{ Vector3.new(2, 60, LOBBY), Vector3.new(-HALF_LOBBY - 1, 30, 0) },
} do
	part({ Name = "LobbyWall", Size = wall[1], CFrame = CFrame.new(wall[2]), Transparency = 1 })
end

do
	local rng = Random.new(7)
	local edge = HALF_LOBBY - 12
	for i = -4, 4 do
		makeTree(i * 44 + rng:NextNumber(-6, 6), -edge, rng, map)
		makeTree(-edge, i * 44 + rng:NextNumber(-6, 6), rng, map)
		makeTree(edge, i * 44 + rng:NextNumber(-6, 6), rng, map)
	end
end

billboard(
	"🌪️ ТІКАЙ ВІД ТОРНАДО\nСтань на бігову доріжку, щоб стати швидшим!",
	Vector3.new(0, 24, 80),
	Vector2.new(70, 16)
)

-- Земля і дорога (сегментами, бо Part не може бути довшим за 2048 студ)
local trackStart = START_Z - 100
local groundStart = HALF_LOBBY
local groundEnd = FINISH_Z + 120
do
	local z = groundStart
	while z < groundEnd do
		local len = math.min(400, groundEnd - z)
		part({
			Name = "Ground",
			Size = Vector3.new(GROUND_W, 4, len),
			CFrame = CFrame.new(0, -2.2, z + len / 2),
			Color = Color3.fromRGB(96, 142, 70),
			Material = Enum.Material.Grass,
		})
		z += len
	end

	z = trackStart
	while z < FINISH_Z do
		local len = math.min(400, FINISH_Z - z)
		part({
			Name = "Road",
			Size = Vector3.new(W, 4, len),
			CFrame = CFrame.new(0, -2, z + len / 2),
			Color = Color3.fromRGB(108, 108, 114),
			Material = Enum.Material.Concrete,
		})
		for _, side in { -1, 1 } do
			part({
				Name = "TrackWall",
				Size = Vector3.new(2, 40, len),
				CFrame = CFrame.new(side * (W / 2 + 1), 20, z + len / 2),
				Transparency = 0.93,
				Color = Color3.fromRGB(200, 225, 255),
				Material = Enum.Material.Glass,
			})
		end
		z += len
	end
end

part({
	Name = "BackWall",
	Size = Vector3.new(W + 4, 40, 2),
	CFrame = CFrame.new(0, 20, trackStart - 1),
	Transparency = 1,
})

-- Бар'єри, через які треба перестрибувати
do
	local barZ = START_Z + 150
	while barZ < FINISH_Z - 60 do
		part({
			Name = "JumpBar",
			Size = Vector3.new(W, 2.5, 2),
			CFrame = CFrame.new(0, 1.25, barZ),
			Color = Color3.fromRGB(255, 140, 0),
			Material = Enum.Material.Neon,
		})
		barZ += Config.JUMP_BAR_STEP
	end
end

-- Позначки відстані
for d = 500, Config.TRACK_LENGTH - 250, 500 do
	billboard(("%d м"):format(d), Vector3.new(0, 26, START_Z + d), Vector2.new(22, 7))
end

-- Стартові ворота (закриті під час відліку)
local gate = part({
	Name = "StartGate",
	Size = Vector3.new(W, 40, 2),
	CFrame = CFrame.new(0, 20, START_Z + 24),
	Color = Color3.fromRGB(255, 60, 60),
	Material = Enum.Material.ForceField,
	Transparency = 1,
	CanCollide = false,
})
local function setGate(closed)
	gate.CanCollide = closed
	gate.Transparency = closed and 0.3 or 1
end

-- Фініш
part({
	Name = "Finish",
	Size = Vector3.new(W, 4, 80),
	CFrame = CFrame.new(0, -2, FINISH_Z + 40),
	Color = Color3.fromRGB(60, 220, 90),
	Material = Enum.Material.Neon,
})
for _, side in { -1, 1 } do
	part({
		Name = "FinishWall",
		Size = Vector3.new(2, 40, 80),
		CFrame = CFrame.new(side * (W / 2 + 1), 20, FINISH_Z + 40),
		Transparency = 0.93,
		Material = Enum.Material.Glass,
	})
end
part({
	Name = "EndWall",
	Size = Vector3.new(W + 4, 40, 2),
	CFrame = CFrame.new(0, 20, FINISH_Z + 81),
	Transparency = 0.93,
	Material = Enum.Material.Glass,
})
billboard("🏁 ФІНІШ", Vector3.new(0, 26, FINISH_Z + 5), Vector2.new(40, 10))

-- Великий золотий кубок на фініші
do
	local GOLD = Color3.fromRGB(255, 200, 50)
	local cx, cz = 0, FINISH_Z + 62
	part({
		Name = "TrophyPedestal",
		Size = Vector3.new(14, 4, 14),
		CFrame = CFrame.new(cx, 2, cz),
		Color = Color3.fromRGB(60, 60, 70),
		Material = Enum.Material.Marble,
	})
	part({
		Name = "TrophyBase",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.5, 8, 8),
		CFrame = CFrame.new(cx, 4.75, cz) * UPRIGHT,
		Color = GOLD,
		Material = Enum.Material.Metal,
	})
	part({
		Name = "TrophyStem",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(5, 2, 2),
		CFrame = CFrame.new(cx, 8, cz) * UPRIGHT,
		Color = GOLD,
		Material = Enum.Material.Metal,
	})
	part({
		Name = "TrophyBowlBottom",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(9, 9, 9),
		CFrame = CFrame.new(cx, 13, cz),
		Color = GOLD,
		Material = Enum.Material.Metal,
	})
	local bowl = part({
		Name = "TrophyBowl",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(7, 10, 10),
		CFrame = CFrame.new(cx, 16.5, cz) * UPRIGHT,
		Color = GOLD,
		Material = Enum.Material.Metal,
	})
	for _, side in { -1, 1 } do
		part({
			Name = "TrophyHandle",
			Size = Vector3.new(3, 1, 1),
			CFrame = CFrame.new(cx + side * 6.3, 18.5, cz),
			Color = GOLD,
			Material = Enum.Material.Metal,
		})
		part({
			Name = "TrophyHandle",
			Size = Vector3.new(1, 5, 1),
			CFrame = CFrame.new(cx + side * 7.3, 16.5, cz),
			Color = GOLD,
			Material = Enum.Material.Metal,
		})
		part({
			Name = "TrophyHandle",
			Size = Vector3.new(3, 1, 1),
			CFrame = CFrame.new(cx + side * 6.3, 14.5, cz),
			Color = GOLD,
			Material = Enum.Material.Metal,
		})
	end
	local glow = Instance.new("PointLight")
	glow.Color = GOLD
	glow.Range = 40
	glow.Brightness = 2
	glow.Parent = bowl
	billboard("🏆 Кубки за втечу від торнадо", Vector3.new(cx, 27, cz), Vector2.new(34, 6))
end

----------------------------------------------------------------------
-- Декорації, які торнадо зносить: дерева, будинки, ящики на дорозі
----------------------------------------------------------------------
local WALL_COLORS = {
	Color3.fromRGB(196, 176, 150),
	Color3.fromRGB(170, 96, 80),
	Color3.fromRGB(150, 160, 170),
	Color3.fromRGB(215, 205, 180),
}
local ROOF_COLORS = {
	Color3.fromRGB(110, 50, 45),
	Color3.fromRGB(70, 75, 85),
	Color3.fromRGB(90, 70, 50),
}

local sceneryFolder
local destructibles = {}
local nextDestructible = 1

local function buildScenery()
	if sceneryFolder then
		sceneryFolder:Destroy()
	end
	sceneryFolder = Instance.new("Folder")
	sceneryFolder.Name = "Scenery"
	sceneryFolder.Parent = map
	destructibles = {}
	local rng = Random.new()
	local minX = W / 2 + 16
	local maxX = GROUND_W / 2 - 20

	-- Дерева
	local z = groundStart + 30
	while z < FINISH_Z + 100 do
		for _, side in { -1, 1 } do
			local x = side * rng:NextNumber(minX, maxX)
			local tz = z + rng:NextNumber(-18, 18)
			table.insert(destructibles, { z = tz, parts = makeTree(x, tz, rng, sceneryFolder) })
		end
		z += 42
	end

	-- Будинки
	z = START_Z + 60
	local flip = 1
	while z < FINISH_Z do
		local side = flip
		flip = -flip
		local x = side * rng:NextNumber(minX + 20, minX + 70)
		local hz = z + rng:NextNumber(-30, 30)
		local w, h, d = 26, 14, 20
		local body = part({
			Name = "House",
			Size = Vector3.new(w, h, d),
			CFrame = CFrame.new(x, h / 2, hz),
			Color = WALL_COLORS[rng:NextInteger(1, #WALL_COLORS)],
			Material = Enum.Material.Brick,
		}, sceneryFolder)
		local s = d / math.sqrt(2)
		local roof = part({
			Name = "Roof",
			Size = Vector3.new(w + 2, s, s),
			CFrame = CFrame.new(x, h, hz) * CFrame.Angles(math.pi / 4, 0, 0),
			Color = ROOF_COLORS[rng:NextInteger(1, #ROOF_COLORS)],
			Material = Enum.Material.Slate,
		}, sceneryFolder)
		local door = part({
			Name = "Door",
			Size = Vector3.new(0.6, 8, 4),
			CFrame = CFrame.new(x - side * (w / 2), 4, hz),
			Color = Color3.fromRGB(80, 52, 34),
			Material = Enum.Material.Wood,
		}, sceneryFolder)
		table.insert(destructibles, { z = hz, parts = { body, roof, door } })
		z += 130
	end

	-- Ящики на дорозі: їх треба оббігати
	z = START_Z + 225
	while z < FINISH_Z - 80 do
		for _ = 1, 2 do
			local crate = part({
				Name = "Crate",
				Size = Vector3.new(7, 7, 7),
				CFrame = CFrame.new(rng:NextNumber(-W / 2 + 8, W / 2 - 8), 3.5, z + rng:NextNumber(-20, 20))
					* CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				Color = Color3.fromRGB(150, 110, 70),
				Material = Enum.Material.WoodPlanks,
			}, sceneryFolder)
			table.insert(destructibles, { z = crate.Position.Z, parts = { crate } })
		end
		z += Config.JUMP_BAR_STEP
	end

	table.sort(destructibles, function(a, b)
		return a.z < b.z
	end)
	nextDestructible = 1
end

-- Торнадо підхоплює все, до чого дійшов
local function destroyUpTo(zLimit)
	while nextDestructible <= #destructibles and destructibles[nextDestructible].z < zLimit do
		local item = destructibles[nextDestructible]
		nextDestructible += 1
		for _, p in item.parts do
			if p.Parent then
				p.CanCollide = false
				p.Anchored = false
				p.AssemblyLinearVelocity =
					Vector3.new(math.random(-60, 60), math.random(90, 170), math.random(0, 70))
				p.AssemblyAngularVelocity =
					Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
				Debris:AddItem(p, 7)
			end
		end
	end
end

buildScenery()

----------------------------------------------------------------------
-- Торнадо: сервер рухає лише невидиме ядро, воронку малює клієнт (TornadoFX)
----------------------------------------------------------------------
local tornado = Instance.new("Model")
tornado.Name = "Tornado"

local core = Instance.new("Part")
core.Name = "Core"
core.Anchored = true
core.CanCollide = false
core.CanQuery = false
core.CanTouch = false
core.Transparency = 1
core.Size = Vector3.new(4, 4, 4)
core.Parent = tornado
tornado.PrimaryPart = core

local function updateTornado(tz, t)
	core.CFrame = CFrame.new(math.sin(t * 0.35) * W * 0.12, 0, tz)
end

----------------------------------------------------------------------
-- Статистика гравців
----------------------------------------------------------------------
local stats = {} -- [player] = { speed, cups, totalCups = IntValue; owned = { [id] = true }; equipped = id }
local participants = {} -- [player] = "running" | "finished" | "dead"

local function getHumanoid(p)
	local c = p.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function getRoot(p)
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function multiplier(p)
	local s = stats[p]
	return 1 + (s and s.totalCups.Value or 0) * Config.CUP_MULT_BONUS
end

local function applyWalkSpeed(p)
	local hum = getHumanoid(p)
	local s = stats[p]
	if hum and s then
		-- Швидкість = база + накачана швидкість + буст від одягненого сліду
		local boost = p:GetAttribute("TrailBoost") or 0
		hum.WalkSpeed = math.min(
			Config.MAX_WALKSPEED,
			Config.BASE_WALKSPEED + s.speed.Value * Config.SPEED_TO_WALKSPEED + boost
		)
	end
end

local function addSpeed(p, amount)
	local s = stats[p]
	if not s or amount <= 0 then
		return 0
	end
	local gain = math.floor(amount * multiplier(p) + 0.5)
	s.speed.Value += gain
	return gain
end

local function teleport(p, pos)
	local c = p.Character
	if c then
		c:PivotTo(CFrame.lookAt(pos, pos + Vector3.zAxis))
	end
end

local function lobbyPos()
	return Vector3.new(math.random(-20, 20), 4, math.random(-20, 20))
end

----------------------------------------------------------------------
-- Збереження (працює в опублікованій грі з увімкненим API Services)
----------------------------------------------------------------------
local store
pcall(function()
	store = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
end)

local function loadData(p)
	if not store then
		return nil
	end
	local ok, data = pcall(function()
		return store:GetAsync("u_" .. p.UserId)
	end)
	if not ok then
		warn("[TornadoEscape] Не вдалося завантажити дані:", data)
		return nil
	end
	return data
end

local function saveData(p)
	local s = stats[p]
	if not store or not s then
		return
	end
	local ok, err = pcall(function()
		local owned = {}
		for id in s.owned do
			table.insert(owned, id)
		end
		store:SetAsync("u_" .. p.UserId, {
			speed = s.speed.Value,
			cups = s.cups.Value,
			totalCups = s.totalCups.Value,
			owned = owned,
			equipped = s.equipped,
		})
	end)
	if not ok then
		warn("[TornadoEscape] Не вдалося зберегти дані:", err)
	end
end

----------------------------------------------------------------------
-- Магазин слідів: купуються за кубки, слід тягнеться за гравцем
----------------------------------------------------------------------
local trailById = {}
for _, def in Config.TRAILS do
	trailById[def.id] = def
end

local function applyTrail(p)
	local s = stats[p]
	if not s then
		return
	end
	local def = trailById[s.equipped]
	p:SetAttribute("TrailBoost", def and def.boost or 0)
	applyWalkSpeed(p)

	local root = getRoot(p)
	if not root then
		return
	end
	for _, name in { "ShopTrail", "TrailTop", "TrailBottom" } do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	if not def then
		return
	end
	local top = Instance.new("Attachment")
	top.Name = "TrailTop"
	top.Position = Vector3.new(0, 1.8, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Name = "TrailBottom"
	bottom.Position = Vector3.new(0, -2.6, 0)
	bottom.Parent = root

	local trail = Instance.new("Trail")
	trail.Name = "ShopTrail"
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = Config.colorSequence(def.colors)
	trail.Lifetime = 1
	trail.MinLength = 0.05
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.LightInfluence = 0
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	trail.Parent = root
end

local function shopState(s, ok, message)
	local owned = {}
	for id in s.owned do
		table.insert(owned, id)
	end
	return { ok = ok, message = message, owned = owned, equipped = s.equipped, cups = s.cups.Value }
end

shopRemote.OnServerInvoke = function(p, action, id)
	local s = stats[p]
	if not s then
		return { ok = false, message = "Дані ще завантажуються", owned = {}, equipped = "", cups = 0 }
	end
	local def = type(id) == "string" and trailById[id] or nil

	if action == "buy" then
		if not def then
			return shopState(s, false, "Немає такого сліду")
		elseif s.owned[def.id] then
			return shopState(s, false, "Цей слід уже куплено")
		elseif s.cups.Value < def.price then
			return shopState(s, false, ("Не вистачає кубків: треба %d 🏆"):format(def.price))
		end
		s.cups.Value -= def.price
		s.owned[def.id] = true
		s.equipped = def.id
		applyTrail(p)
		task.spawn(saveData, p)
		return shopState(s, true, "Куплено: " .. def.name)
	elseif action == "equip" then
		if not def or not s.owned[def.id] then
			return shopState(s, false, "Спочатку купи цей слід")
		end
		s.equipped = def.id
		applyTrail(p)
		return shopState(s, true, "Одягнено: " .. def.name)
	elseif action == "unequip" then
		s.equipped = ""
		applyTrail(p)
		return shopState(s, true, "Слід знято")
	end
	return shopState(s, true, nil)
end

local seen = {}
local function onPlayerAdded(p)
	if seen[p] then
		return
	end
	seen[p] = true
	pcall(function()
		p.DevEnableMouseLock = false -- замість стандартного працює власний Shift Lock (ShiftLock)
	end)

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local speed = Instance.new("IntValue")
	speed.Name = "Швидкість"
	speed.Parent = leaderstats
	local cups = Instance.new("IntValue")
	cups.Name = "Кубки"
	cups.Parent = leaderstats

	-- Усі зароблені кубки (і витрачені теж): від них залежить множник швидкості
	local totalCups = Instance.new("IntValue")
	totalCups.Name = "TotalCups"

	local owned = {}
	local equipped = ""
	local data = loadData(p)
	if type(data) == "table" then
		speed.Value = tonumber(data.speed) or 0
		cups.Value = tonumber(data.cups) or tonumber(data.wins) or 0
		totalCups.Value = tonumber(data.totalCups) or cups.Value
		if type(data.owned) == "table" then
			for _, id in data.owned do
				if trailById[id] then
					owned[id] = true
				end
			end
		end
		if type(data.equipped) == "string" and owned[data.equipped] then
			equipped = data.equipped
		end
	end
	if not p.Parent then
		return
	end

	stats[p] = { speed = speed, cups = cups, totalCups = totalCups, owned = owned, equipped = equipped }
	totalCups.Parent = p
	leaderstats.Parent = p
	speed.Changed:Connect(function()
		applyWalkSpeed(p)
	end)

	local function onCharacter(char)
		local hum = char:WaitForChild("Humanoid")
		applyWalkSpeed(p)
		char:WaitForChild("HumanoidRootPart")
		applyTrail(p)
		hum.Died:Connect(function()
			if participants[p] == "running" then
				participants[p] = "dead"
			end
		end)
	end
	p.CharacterAdded:Connect(onCharacter)
	if p.Character then
		task.spawn(onCharacter, p.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(p)
	saveData(p)
	stats[p] = nil
	participants[p] = nil
	seen[p] = nil
end)

game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		saveData(p)
	end
end)

task.spawn(function()
	while true do
		task.wait(Config.AUTOSAVE_INTERVAL)
		for p in stats do
			task.spawn(saveData, p)
		end
	end
end)

----------------------------------------------------------------------
-- Бігові доріжки в лобі: досить стати на доріжку, персонаж сам біжить на місці й качає швидкість
----------------------------------------------------------------------
local treadmillFolder = Instance.new("Folder")
treadmillFolder.Name = "Treadmills"
treadmillFolder.Parent = map

local BELT_W, BELT_L = 8, 18
local treadmills = {}

local function makeTreadmill(x, z)
	local model = Instance.new("Model")
	model.Name = "Treadmill"
	model.Parent = treadmillFolder

	part({
		Name = "Base",
		Size = Vector3.new(BELT_W + 2, 0.8, BELT_L + 2),
		CFrame = CFrame.new(x, 0.4, z),
		Color = Color3.fromRGB(45, 45, 52),
		Material = Enum.Material.Metal,
	}, model)
	local belt = part({
		Name = "Belt",
		Size = Vector3.new(BELT_W, 0.4, BELT_L),
		CFrame = CFrame.new(x, 1, z),
		Color = Color3.fromRGB(24, 24, 28),
		Material = Enum.Material.Rubber,
	}, model)
	-- Смужки на стрічці: клієнт рухає їх, щоб було видно, що стрічка їде
	for i = 0, 5 do
		local stripe = part({
			Name = "Stripe",
			Size = Vector3.new(BELT_W - 0.6, 0.06, 0.5),
			CFrame = CFrame.new(x, 1.22, z - BELT_L / 2 + 1.5 + i * 3),
			Color = Color3.fromRGB(230, 230, 235),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CanQuery = false,
		}, model)
		stripe:SetAttribute("Phase", 1.5 + i * 3)
	end
	-- Поручні з боків і панель спереду
	for _, side in { -1, 1 } do
		part({
			Name = "Rail",
			Size = Vector3.new(0.6, 0.6, BELT_L * 0.6),
			CFrame = CFrame.new(x + side * (BELT_W / 2 + 0.5), 4.2, z + BELT_L * 0.2),
			Color = Color3.fromRGB(200, 60, 60),
			Material = Enum.Material.Metal,
		}, model)
		part({
			Name = "RailPost",
			Size = Vector3.new(0.6, 4, 0.6),
			CFrame = CFrame.new(x + side * (BELT_W / 2 + 0.5), 2.2, z + BELT_L / 2),
			Color = Color3.fromRGB(70, 70, 78),
			Material = Enum.Material.Metal,
		}, model)
		part({
			Name = "RailPost",
			Size = Vector3.new(0.6, 4, 0.6),
			CFrame = CFrame.new(x + side * (BELT_W / 2 + 0.5), 2.2, z - BELT_L * 0.1),
			Color = Color3.fromRGB(70, 70, 78),
			Material = Enum.Material.Metal,
		}, model)
	end
	local console = part({
		Name = "Console",
		Size = Vector3.new(BELT_W + 1.6, 6, 0.8),
		CFrame = CFrame.new(x, 3.8, z + BELT_L / 2 + 0.4),
		Color = Color3.fromRGB(35, 35, 42),
		Material = Enum.Material.Metal,
	}, model)

	local screen = Instance.new("SurfaceGui")
	screen.Face = Enum.NormalId.Front
	screen.LightInfluence = 0
	screen.CanvasSize = Vector2.new(400, 250)
	screen.Parent = console
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(10, 30, 20)
	label.TextColor3 = Color3.fromRGB(90, 255, 140)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = "🏃 СТАНЬ\n+⚡"
	label.Parent = screen

	table.insert(treadmills, { x = x, z = z, belt = belt, label = label, speed = 0 })
end

do
	local perRow = math.ceil(Config.TREADMILL_COUNT / 2)
	local made = 0
	for _, rowZ in { 46, -46 } do
		for i = 1, perRow do
			if made < Config.TREADMILL_COUNT then
				makeTreadmill((i - (perRow + 1) / 2) * 16, rowZ)
				made += 1
			end
		end
	end
end

local function findTreadmill(pos)
	if pos.Y > 9 then
		return nil
	end
	for _, tm in treadmills do
		if math.abs(pos.X - tm.x) < BELT_W / 2 + 0.5 and math.abs(pos.Z - tm.z) < BELT_L / 2 + 0.5 then
			return tm
		end
	end
	return nil
end

-- Приріст швидкості: на біговій доріжці досить просто стояти, за звичайний біг дається трохи
task.spawn(function()
	while true do
		task.wait(Config.RUN_TICK)
		local wanted = {} -- [treadmill] = швидкість стрічки
		local earned = {}
		for p in stats do
			local hum = getHumanoid(p)
			local root = getRoot(p)
			if hum and root and hum.Health > 0 and participants[p] ~= "dead" then
				local v = root.AssemblyLinearVelocity
				local tm = findTreadmill(root.Position)
				if tm then
					-- Іти не треба: стрічка лише намальована рухомою і гравця не зносить
					wanted[tm] = math.max(wanted[tm] or 0, hum.WalkSpeed)
					earned[tm] = addSpeed(p, Config.TREADMILL_GAIN)
				elseif Vector3.new(v.X, 0, v.Z).Magnitude > 4 then
					addSpeed(p, Config.RUN_GAIN)
				end
				local onTreadmill = tm ~= nil
				if p:GetAttribute("OnTreadmill") ~= onTreadmill then
					p:SetAttribute("OnTreadmill", onTreadmill) -- клієнт вмикає анімацію бігу
				end
			elseif p:GetAttribute("OnTreadmill") then
				p:SetAttribute("OnTreadmill", false)
			end
		end
		for _, tm in treadmills do
			local speed = wanted[tm] or 0
			if speed ~= tm.speed then
				tm.speed = speed
				tm.belt:SetAttribute("BeltSpeed", speed) -- клієнт рухає смужки з цією швидкістю
			end
			local text = earned[tm] and ("+%d ⚡"):format(earned[tm]) or "🏃 СТАНЬ\n+⚡"
			if tm.label.Text ~= text then
				tm.label.Text = text
			end
		end
	end
end)

----------------------------------------------------------------------
-- Раунди
----------------------------------------------------------------------
local function catchPlayer(p, hum, root)
	participants[p] = "dead"
	local dist = math.max(0, math.floor(root.Position.Z - START_Z))
	local bonus = addSpeed(p, math.floor(dist / Config.DISTANCE_PER_BONUS))
	flungEvent:FireClient(p, Vector3.new(math.random(-70, 70), 170, math.random(-30, 60)))
	notifyEvent:FireClient(p, ("Торнадо наздогнав! +%d ⚡ за %d м"):format(bonus, dist), Color3.fromRGB(255, 90, 90))
	task.delay(2, function()
		if hum.Parent and hum.Health > 0 then
			hum.Health = 0
		end
	end)
end

local function finishPlayer(p)
	participants[p] = "finished"
	-- Кубки за втечу від торнадо: що сильніше торнадо, то більше кубків
	local s = stats[p]
	local cupsGain = levelValue.Value * Config.CUPS_PER_LEVEL
	if s then
		s.cups.Value += cupsGain
		s.totalCups.Value += cupsGain
	end
	local bonus = addSpeed(p, Config.FINISH_BONUS * levelValue.Value)
	notifyEvent:FireClient(
		p,
		("🏆 Ти втік від торнадо! +%d 🏆, +%d ⚡"):format(cupsGain, bonus),
		Color3.fromRGB(255, 215, 60)
	)
	task.delay(1.5, function()
		if p.Parent then
			teleport(p, lobbyPos())
		end
	end)
end

local function runRound()
	buildScenery()
	participants = {}
	local count = 0
	local half = math.floor(W / 2) - 8
	for _, p in Players:GetPlayers() do
		local hum = getHumanoid(p)
		local root = getRoot(p)
		-- Хто стоїть на біговій доріжці, той пропускає забіг і тренується далі
		if hum and root and hum.Health > 0 and stats[p] and not findTreadmill(root.Position) then
			participants[p] = "running"
			count += 1
			teleport(p, Vector3.new(math.random(-half, half), 4, START_Z + math.random(2, 14)))
			roundStartEvent:FireClient(p)
		end
	end
	if count == 0 then
		return
	end

	setGate(true)
	local level = levelValue.Value
	local accel = Config.TORNADO_ACCEL * (1 + (level - 1) * Config.LEVEL_ACCEL_STEP)
	local speed = Config.TORNADO_START_SPEED
	local tz = START_Z - Config.TORNADO_START_GAP
	local t = 0
	updateTornado(tz, t)
	tornado.Parent = workspace
	destroyUpTo(tz + Config.TORNADO_RADIUS)

	-- Відлік: торнадо крутиться на місці
	for i = 3, 1, -1 do
		status.Value = ("Рівень %d · Приготуйся... %d"):format(level, i)
		local e = 0
		while e < 1 do
			local dt = RunService.Heartbeat:Wait()
			e += dt
			t += dt
			updateTornado(tz, t)
		end
	end

	setGate(false)
	local elapsed = 0
	local lastStatus = ""
	while true do
		local dt = RunService.Heartbeat:Wait()
		t += dt
		elapsed += dt
		speed = math.min(Config.TORNADO_MAX_SPEED, speed + accel * dt)
		tz += speed * dt
		updateTornado(tz, t)
		destroyUpTo(tz + Config.TORNADO_RADIUS)

		local running = 0
		for p, state in participants do
			if state == "running" then
				local hum = getHumanoid(p)
				local root = getRoot(p)
				if not p.Parent or not hum or not root or hum.Health <= 0 or root.Position.Y < -40 then
					participants[p] = "dead"
				elseif root.Position.Z >= FINISH_Z then
					finishPlayer(p)
				elseif root.Position.Z < tz + Config.TORNADO_RADIUS then
					catchPlayer(p, hum, root)
				else
					running += 1
				end
			end
		end

		local text = ("🌪️ ТІКАЙ! Швидкість торнадо: %d · Біжать: %d"):format(math.floor(speed), running)
		if text ~= lastStatus then
			lastStatus = text
			status.Value = text
		end

		if running == 0 or elapsed > Config.ROUND_MAX_TIME then
			break
		end
	end

	local winners = 0
	for p, state in participants do
		if state == "finished" then
			winners += 1
		elseif state == "running" and p.Parent then
			teleport(p, lobbyPos())
		end
	end

	if winners > 0 then
		levelValue.Value += 1
		status.Value = ("Втекли %d з %d! Торнадо стає сильнішим..."):format(winners, count)
	else
		levelValue.Value = math.max(1, levelValue.Value - 1)
		status.Value = "Торнадо переміг усіх! Тренуйся більше 💪"
	end

	-- Торнадо ще кілька секунд іде далі й зникає
	local e = 0
	while e < 5 do
		local dt = RunService.Heartbeat:Wait()
		e += dt
		t += dt
		tz += speed * dt
		updateTornado(tz, t)
		destroyUpTo(tz + Config.TORNADO_RADIUS)
	end
	tornado.Parent = nil
	participants = {}
end

while true do
	for i = Config.INTERMISSION, 1, -1 do
		status.Value = ("🏃 Забіг через %d с · Рівень торнадо: %d · на доріжці забіг пропускаєш"):format(i, levelValue.Value)
		task.wait(1)
	end
	runRound()
end

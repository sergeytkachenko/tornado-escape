-- GameManager: карта, торнадо, раунди, статистика, збереження
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local AnalyticsService = game:GetService("AnalyticsService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Hats = require(ReplicatedStorage:WaitForChild("Hats"))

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
local sfxEvent = remote("Sfx") -- клієнт грає звук за назвою
local gustEvent = remote("Gust") -- порив вітру зносить гравця вбік
local smashEvent = remote("Smash") -- гравець збив перешкоду: клієнт каже яку, сервер перевіряє й показує іншим
local trainEvent = remote("TrainHit") -- гравець натиснув у ритм на біговій доріжці

local shopRemote = Instance.new("RemoteFunction")
shopRemote.Name = "Shop"
shopRemote.Parent = remotes

local status = Instance.new("StringValue")
status.Name = "Status"
status.Value = "Loading..."
status.Parent = ReplicatedStorage

local levelValue = Instance.new("IntValue")
levelValue.Name = "Level"
levelValue.Value = 1
levelValue.Parent = ReplicatedStorage

-- Рядок про трасу й подію поточного забігу, його показує HUD
local roundInfo = Instance.new("StringValue")
roundInfo.Name = "RoundInfo"
roundInfo.Parent = ReplicatedStorage
ReplicatedStorage:SetAttribute("RoundEvent", "none")

----------------------------------------------------------------------
-- Освітлення: сонячний мультяшний день. Під час забігу небо трохи хмарніє (це робить TornadoFX на клієнті).
-- Якість тіней і хмар Roblox сам знижує на слабких телефонах.
----------------------------------------------------------------------
Lighting.ClockTime = 14.5
Lighting.Brightness = 2.6
Lighting.OutdoorAmbient = Color3.fromRGB(146, 152, 172)
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.27
atmosphere.Haze = 1
atmosphere.Color = Color3.fromRGB(190, 215, 240)
atmosphere.Decay = Color3.fromRGB(110, 145, 190)
atmosphere.Parent = Lighting
do
	-- Прикраси світла. Кожна окремо в pcall: частину властивостей справжній сервер скрипту не дозволяє,
	-- хоч хмарний тест і дозволяє. Помилка тут не сміє зупинити побудову карти, бо гравці впадуть у порожнечу.
	-- Lighting.LightingStyle не чіпати: саме на світлі v43 сервер зупинився.
	local function decorate(what, build)
		local ok, err = pcall(build)
		if not ok then
			warn("[light]", what, err)
		end
	end
	local function effect(class, props)
		local e = Instance.new(class)
		for k, v in props do
			e[k] = v
		end
		e.Parent = if class == "Clouds" then workspace.Terrain else Lighting -- хмари видно лише в Terrain
	end

	decorate("warmLight", function()
		Lighting.Ambient = Color3.fromRGB(96, 100, 118)
		Lighting.ColorShift_Top = Color3.fromRGB(38, 30, 12) -- освітлене сонцем трохи тепліше
		atmosphere.Glare = 0.2
	end)
	decorate("shadows", function()
		Lighting.GlobalShadows = true
		Lighting.ShadowSoftness = 0.35
	end)
	decorate("clouds", function()
		effect("Clouds", { Cover = 0.52, Density = 0.5, Color = Color3.fromRGB(255, 255, 255) })
	end)
	-- Сяйво навколо яскравого (кубки, прискорювачі, фініш) і промені сонця. Слабкі, щоб не сліпило.
	decorate("bloom", function()
		effect("BloomEffect", { Intensity = 0.25, Size = 18, Threshold = 1.6 })
	end)
	decorate("sunRays", function()
		effect("SunRaysEffect", { Intensity = 0.07, Spread = 0.6 })
	end)
	-- Соковитіші кольори. Затемнення бурі — окремий ефект StormTint на клієнті.
	decorate("colours", function()
		effect("ColorCorrectionEffect", { Name = "Daylight", Saturation = 0.16, Contrast = 0.06, TintColor = Color3.fromRGB(255, 252, 244) })
	end)
end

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
	Color3.fromRGB(76, 168, 66),
	Color3.fromRGB(104, 190, 78),
	Color3.fromRGB(58, 146, 72),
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

-- Замість дерев: кактуси в пустелі, засніжені ялинки взимку, ліхтарі в місті
local function makeCactus(x, z, rng, parent)
	local h = rng:NextNumber(8, 14)
	local green = Color3.fromRGB(70, 140, 80)
	local trunk = part({
		Name = "Cactus",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, 3, 3),
		CFrame = CFrame.new(x, h / 2, z) * UPRIGHT,
		Color = green,
		Material = Enum.Material.Grass,
	}, parent)
	local joint = part({
		Name = "CactusArm",
		Size = Vector3.new(2.6, 1.8, 1.8),
		CFrame = CFrame.new(x + 1.6, h * 0.45, z),
		Color = green,
		Material = Enum.Material.Grass,
	}, parent)
	local arm = part({
		Name = "CactusArm",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h * 0.4, 2, 2),
		CFrame = CFrame.new(x + 2.6, h * 0.62, z) * UPRIGHT,
		Color = green,
		Material = Enum.Material.Grass,
	}, parent)
	return { trunk, joint, arm }
end

local PINE_LAYERS = {
	{ size = 12, color = Color3.fromRGB(50, 110, 70), material = Enum.Material.Grass },
	{ size = 9, color = Color3.fromRGB(90, 150, 110), material = Enum.Material.Grass },
	{ size = 6, color = Color3.fromRGB(240, 246, 252), material = Enum.Material.Snow },
}

local function makePine(x, z, rng, parent)
	local h = rng:NextNumber(5, 8)
	local parts = {
		part({
			Name = "Trunk",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(h, 2.2, 2.2),
			CFrame = CFrame.new(x, h / 2, z) * UPRIGHT,
			Color = TRUNK_COLOR,
			Material = Enum.Material.Wood,
		}, parent),
	}
	local y = h + 3
	for _, layer in PINE_LAYERS do
		table.insert(
			parts,
			part({
				Name = "Crown",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(layer.size, layer.size, layer.size),
				CFrame = CFrame.new(x, y, z),
				Color = layer.color,
				Material = layer.material,
			}, parent)
		)
		y += layer.size * 0.55
	end
	return parts
end

local function makeLamp(x, z, _rng, parent)
	local h = 16
	local pole = part({
		Name = "LampPole",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, 0.8, 0.8),
		CFrame = CFrame.new(x, h / 2, z) * UPRIGHT,
		Color = Color3.fromRGB(60, 60, 68),
		Material = Enum.Material.Metal,
	}, parent)
	local lamp = part({
		Name = "Lamp",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.4, 2.4, 2.4),
		CFrame = CFrame.new(x, h + 0.8, z),
		Color = Color3.fromRGB(255, 236, 170),
		Material = Enum.Material.Neon,
	}, parent)
	return { pole, lamp }
end

-- Теми траси. Луг є завжди, решта з'являється, коли хтось на сервері купив цей світ.
local THEMES = {
	meadow = {
		name = "Meadow",
		icon = "🌳",
		ground = Color3.fromRGB(104, 176, 78),
		groundMat = Enum.Material.Grass,
		road = Color3.fromRGB(122, 124, 136),
		roadMat = Enum.Material.Concrete,
		air = Color3.fromRGB(190, 215, 240),
		decay = Color3.fromRGB(110, 145, 190),
		prop = makeTree,
	},
	desert = {
		name = "Desert",
		icon = "🏜️",
		ground = Color3.fromRGB(240, 206, 128),
		groundMat = Enum.Material.Sand,
		road = Color3.fromRGB(190, 146, 100),
		roadMat = Enum.Material.Sandstone,
		air = Color3.fromRGB(248, 222, 178),
		decay = Color3.fromRGB(214, 160, 106),
		prop = makeCactus,
	},
	winter = {
		name = "Winter",
		icon = "❄️",
		ground = Color3.fromRGB(236, 241, 248),
		groundMat = Enum.Material.Snow,
		road = Color3.fromRGB(172, 204, 232),
		roadMat = Enum.Material.Concrete,
		air = Color3.fromRGB(216, 232, 250),
		decay = Color3.fromRGB(146, 176, 218),
		prop = makePine,
	},
	city = {
		name = "City",
		icon = "🏙️",
		ground = Color3.fromRGB(104, 112, 130),
		groundMat = Enum.Material.Asphalt,
		road = Color3.fromRGB(68, 72, 86),
		roadMat = Enum.Material.Asphalt,
		air = Color3.fromRGB(186, 198, 226),
		decay = Color3.fromRGB(120, 130, 172),
		prop = makeLamp,
	},
}

-- Лобі
part({
	Name = "Lobby",
	Size = Vector3.new(LOBBY, 4, LOBBY),
	CFrame = CFrame.new(0, -2, 0),
	Color = Color3.fromRGB(104, 186, 82),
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
	"🌪️ RUN FROM THE TORNADO\nStand on a treadmill to get faster!",
	Vector3.new(0, 24, 80),
	Vector2.new(70, 16)
)

-- Цікаві місця в лобі: арка в бік траси, крамничка, батути й оглядова вежа.
-- Стоять осторонь від появи гравця, доріжок і майданчиків світів, щоб нікому не заважати.
do
	local landmarks = Instance.new("Folder")
	landmarks.Name = "Landmarks"
	landmarks.Parent = map
	local PLASTIC = Enum.Material.SmoothPlastic
	local WHITE = Color3.fromRGB(245, 245, 250)
	local RED = Color3.fromRGB(230, 70, 70)
	local WOOD = Color3.fromRGB(176, 124, 78)

	-- Арка: показує, у який бік траса. Іти крізь неї не треба, на старт переносить сам забіг.
	local archZ = HALF_LOBBY - 14
	for _, side in { -1, 1 } do
		for i = 0, 3 do
			part({
				Name = "ArchPillar",
				Size = Vector3.new(5, 5, 5),
				CFrame = CFrame.new(side * 26, 2.5 + i * 5, archZ),
				Color = if i % 2 == 0 then RED else WHITE,
				Material = PLASTIC,
			}, landmarks)
		end
	end
	for i = 0, 11 do -- картата перекладина, як фінішний прапор
		for row = 0, 1 do
			part({
				Name = "ArchBeam",
				Size = Vector3.new(4.75, 3, 4),
				CFrame = CFrame.new((i - 5.5) * 4.75, 21.5 + row * 3, archZ),
				Color = if (i + row) % 2 == 0 then Color3.fromRGB(35, 35, 42) else WHITE,
				Material = PLASTIC,
			}, landmarks)
		end
	end
	billboard("🏁 RACE TRACK\nThe race starts by itself", Vector3.new(0, 14, archZ), Vector2.new(38, 9))

	-- Крамничка: біля прилавка з'являється кнопка, яка відкриває магазин (її робить Shop)
	local shopCF = CFrame.lookAt(Vector3.new(100, 0, 100), Vector3.zero)
	local function shopPart(name, size, offset, color, material)
		return part({ Name = name, Size = size, CFrame = shopCF * offset, Color = color, Material = material or PLASTIC }, landmarks)
	end
	shopPart("ShopCounter", Vector3.new(20, 3.6, 3), CFrame.new(0, 1.8, -4), WOOD, Enum.Material.WoodPlanks)
	shopPart("ShopWall", Vector3.new(20, 11, 0.8), CFrame.new(0, 5.5, 5), Color3.fromRGB(90, 150, 220))
	for _, side in { -1, 1 } do
		shopPart("ShopPost", Vector3.new(0.8, 10, 0.8), CFrame.new(side * 9.6, 5, -5), WHITE)
	end
	for i = 0, 9 do -- смугастий дашок
		shopPart(
			"ShopAwning",
			Vector3.new(2.2, 0.5, 13),
			CFrame.new((i - 4.5) * 2.2, 11, -0.8) * CFrame.Angles(math.rad(-10), 0, 0),
			if i % 2 == 0 then RED else WHITE
		)
	end
	for i = 1, math.min(5, #Config.PETS) do -- на прилавку кульки в кольорах улюбленців
		local ball = shopPart("ShopBall", Vector3.new(2, 2, 2), CFrame.new((i - 3) * 3.6, 4.6, -4), Config.PETS[i].color)
		ball.Shape = Enum.PartType.Ball
	end
	billboard("🛒 Shop", Vector3.new(100, 18, 100), Vector2.new(22, 7))

	-- Батути: підкидає клієнт (Trampoline), бо персонажа рухає пристрій самого гравця
	local trampolines = Instance.new("Folder")
	trampolines.Name = "Trampolines"
	trampolines.Parent = landmarks
	for _, spot in {
		{ 95, 0, Color3.fromRGB(255, 120, 190) },
		{ 122, -17, Color3.fromRGB(90, 200, 255) },
		{ 122, 17, Color3.fromRGB(255, 210, 70) },
	} do
		part({
			Name = "TrampolineRim",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1, 19, 19),
			CFrame = CFrame.new(spot[1], 0.5, spot[2]) * UPRIGHT,
			Color = WHITE,
			Material = PLASTIC,
		}, landmarks)
		part({
			Name = "Trampoline",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1.3, 16, 16),
			CFrame = CFrame.new(spot[1], 0.65, spot[2]) * UPRIGHT,
			Color = spot[3],
			Material = Enum.Material.Neon,
		}, trampolines)
	end
	billboard("🤸 Jump!", Vector3.new(113, 24, 0), Vector2.new(20, 6))

	-- Оглядова вежа: сходинки кольорів веселки ведуть на майданчик, звідки видно трасу
	local towerX, towerZ, top = 80, 165, 14
	local RAINBOW = {
		Color3.fromRGB(235, 80, 80),
		Color3.fromRGB(245, 150, 60),
		Color3.fromRGB(250, 215, 80),
		Color3.fromRGB(100, 200, 100),
		Color3.fromRGB(90, 170, 240),
		Color3.fromRGB(150, 110, 230),
	}
	for i = 1, 9 do
		local h = i * top / 10
		part({
			Name = "TowerStep",
			Size = Vector3.new(3, h, 10),
			CFrame = CFrame.new(towerX + 8 + (9 - i) * 3 + 1.5, h / 2, towerZ),
			Color = RAINBOW[(i - 1) % #RAINBOW + 1],
			Material = PLASTIC,
		}, landmarks)
	end
	part({
		Name = "TowerTop",
		Size = Vector3.new(16, 1, 16),
		CFrame = CFrame.new(towerX, top - 0.5, towerZ),
		Color = WOOD,
		Material = Enum.Material.WoodPlanks,
	}, landmarks)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			part({
				Name = "TowerLeg",
				Size = Vector3.new(1.4, top - 1, 1.4),
				CFrame = CFrame.new(towerX + sx * 7, (top - 1) / 2, towerZ + sz * 7),
				Color = Color3.fromRGB(120, 84, 54),
				Material = Enum.Material.Wood,
			}, landmarks)
		end
	end
	for _, rail in { -- поруччя з трьох боків, четвертий для сходинок
		{ Vector3.new(0.6, 3, 16), Vector3.new(-7.7, 1.5, 0) },
		{ Vector3.new(16, 3, 0.6), Vector3.new(0, 1.5, 7.7) },
		{ Vector3.new(16, 3, 0.6), Vector3.new(0, 1.5, -7.7) },
	} do
		part({
			Name = "TowerRail",
			Size = rail[1],
			CFrame = CFrame.new(Vector3.new(towerX, top, towerZ) + rail[2]),
			Color = WHITE,
			Material = PLASTIC,
		}, landmarks)
	end
	billboard("👀 Lookout: watch the race", Vector3.new(towerX, top + 12, towerZ), Vector2.new(30, 5))
end

-- Земля і дорога (сегментами, бо Part не може бути довшим за 2048 студ)
local groundParts, roadParts = {}, {} -- їх перефарбовує тема траси
local trackStart = START_Z - 100
local groundStart = HALF_LOBBY
local groundEnd = FINISH_Z + 120
do
	local z = groundStart
	while z < groundEnd do
		local len = math.min(400, groundEnd - z)
		table.insert(
			groundParts,
			part({
				Name = "Ground",
				Size = Vector3.new(GROUND_W, 4, len),
				CFrame = CFrame.new(0, -2.2, z + len / 2),
				Color = Color3.fromRGB(104, 176, 78),
				Material = Enum.Material.Grass,
			})
		)
		z += len
	end

	z = trackStart
	while z < FINISH_Z do
		local len = math.min(400, FINISH_Z - z)
		table.insert(
			roadParts,
			part({
				Name = "Road",
				Size = Vector3.new(W, 4, len),
				CFrame = CFrame.new(0, -2, z + len / 2),
				Color = Color3.fromRGB(122, 124, 136),
				Material = Enum.Material.Concrete,
			})
		)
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

-- Позначки відстані
for d = 500, Config.TRACK_LENGTH - 250, 500 do
	billboard(("%d m"):format(d), Vector3.new(0, 26, START_Z + d), Vector2.new(22, 7))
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
billboard("🏁 FINISH", Vector3.new(0, 26, FINISH_Z + 5), Vector2.new(40, 10))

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
	billboard("🏆 Escape the tornado to win cups", Vector3.new(cx, 27, cz), Vector2.new(34, 6))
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
local roadObstacles = {} -- { x, z, parts, smashed } перешкод на дорозі: боти їх перестрибують, гравці збивають

local CITY_COLORS = {
	Color3.fromRGB(120, 130, 145),
	Color3.fromRGB(90, 100, 120),
	Color3.fromRGB(150, 150, 155),
	Color3.fromRGB(100, 120, 135),
}
local CAR_COLORS = {
	Color3.fromRGB(200, 50, 50),
	Color3.fromRGB(50, 110, 210),
	Color3.fromRGB(240, 200, 50),
	Color3.fromRGB(235, 235, 240),
}

-- Перешкода на дорозі, яку треба оббігати: ящик, скеля, крижана брила або машина
local function makeObstacle(themeId, x, z, rng, parent)
	local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	if themeId == "desert" then
		return {
			part({
				Name = "Rock",
				Size = Vector3.new(8, 6, 7),
				CFrame = CFrame.new(x, 3, z) * yaw,
				Color = Color3.fromRGB(150, 112, 84),
				Material = Enum.Material.Slate,
			}, parent),
		}
	elseif themeId == "winter" then
		return {
			part({
				Name = "IceBlock",
				Size = Vector3.new(7, 7, 7),
				CFrame = CFrame.new(x, 3.5, z) * yaw,
				Color = Color3.fromRGB(170, 220, 255),
				Material = Enum.Material.Glass,
				Transparency = 0.25,
			}, parent),
		}
	elseif themeId == "city" then
		local carCF = CFrame.new(x, 1.8, z) * yaw
		local body = part({
			Name = "Car",
			Size = Vector3.new(6, 3, 12),
			CFrame = carCF,
			Color = CAR_COLORS[rng:NextInteger(1, #CAR_COLORS)],
			Material = Enum.Material.Metal,
		}, parent)
		local cabin = part({
			Name = "CarCabin",
			Size = Vector3.new(5.4, 2.4, 6),
			CFrame = carCF * CFrame.new(0, 2.7, 0.6),
			Color = Color3.fromRGB(40, 44, 52),
			Material = Enum.Material.Glass,
		}, body)
		return { body, cabin }
	end
	return {
		part({
			Name = "Crate",
			Size = Vector3.new(7, 7, 7),
			CFrame = CFrame.new(x, 3.5, z) * yaw,
			Color = Color3.fromRGB(150, 110, 70),
			Material = Enum.Material.WoodPlanks,
		}, parent),
	}
end

-- Легкі речі, у які весело врізатися. Невидима коробка Hull ловить удар, а шматки в ній розлітаються кожен окремо.
local makeLight
do
	local BALL, TUBE = Enum.PartType.Ball, Enum.PartType.Cylinder
	local rgb = Color3.fromRGB

	local function box(w, h, d, color, x, y, z)
		return { Size = Vector3.new(w, h, d), Color = color, at = CFrame.new(x, y, z) }
	end
	local function ball(size, color, x, y, z)
		return { Size = Vector3.new(size, size, size), Color = color, Shape = BALL, at = CFrame.new(x, y, z) }
	end
	local function tube(h, d, color, x, y, z)
		return { Size = Vector3.new(h, d, d), Color = color, Shape = TUBE, at = CFrame.new(x, y, z) * UPRIGHT }
	end

	local card, card2, straw = rgb(224, 176, 116), rgb(206, 154, 94), rgb(240, 204, 96)
	local melon, melon2, snow = rgb(72, 170, 72), rgb(46, 130, 62), rgb(250, 252, 255)
	local red, blue, yellow = rgb(240, 72, 72), rgb(64, 140, 240), rgb(255, 210, 60)
	local cone, clay, cactus = rgb(255, 122, 40), rgb(214, 112, 66), rgb(70, 160, 84)
	local barrel, steel, white = rgb(176, 104, 58), rgb(120, 136, 156), rgb(250, 250, 250)

	local KINDS = {
		boxes = { hull = Vector3.new(8.4, 7.8, 2.8), box(2.6, 2.6, 2.6, card, -2.8, 1.3, 0), box(2.6, 2.6, 2.6, card2, 0, 1.3, 0), box(2.6, 2.6, 2.6, card, 2.8, 1.3, 0), box(2.6, 2.6, 2.6, card2, -1.4, 3.9, 0), box(2.6, 2.6, 2.6, card, 1.4, 3.9, 0), box(2.6, 2.6, 2.6, yellow, 0, 6.5, 0) },
		pins = { hull = Vector3.new(7, 4, 5), tube(4, 1.3, white, 0, 2, -1.8), tube(4, 1.3, red, -1.5, 2, 0), tube(4, 1.3, white, 1.5, 2, 0), tube(4, 1.3, white, -2.8, 2, 1.8), tube(4, 1.3, red, 0, 2, 1.8), tube(4, 1.3, white, 2.8, 2, 1.8) },
		melons = { hull = Vector3.new(6.4, 5, 6), ball(3, melon, -1.6, 1.5, -1.4), ball(3, melon2, 1.6, 1.5, -1.4), ball(3, melon2, -1.6, 1.5, 1.6), ball(3, melon, 1.6, 1.5, 1.6), ball(3, melon, 0, 3.9, 0) },
		hay = { hull = Vector3.new(8, 7, 4), box(3.8, 3.4, 4, straw, -2, 1.7, 0), box(3.8, 3.4, 4, straw, 2, 1.7, 0), box(3.8, 3.4, 4, yellow, 0, 5.1, 0) },
		barrels = { hull = Vector3.new(7, 8, 4), tube(4, 3.2, barrel, -1.8, 2, 0), tube(4, 3.2, barrel, 1.8, 2, 0), tube(4, 3.2, red, 0, 6, 0) },
		pots = { hull = Vector3.new(7.6, 3.4, 3), tube(3, 2.2, clay, -2.7, 1.5, 0), ball(2.8, clay, 0, 1.4, 0.3), tube(3, 2.2, blue, 2.7, 1.5, 0) },
		cactus = { hull = Vector3.new(6, 8, 2.4), tube(8, 2.2, cactus, 0, 4, 0), box(2, 1.4, 1.4, cactus, -1.9, 3.4, 0), tube(3, 1.4, cactus, -2.6, 4.8, 0), box(2, 1.4, 1.4, cactus, 1.9, 4.6, 0), ball(1.6, rgb(255, 122, 196), 0, 8.3, 0) },
		snowman = { hull = Vector3.new(5, 10, 5), ball(5, snow, 0, 2.3, 0), ball(3.8, snow, 0, 5.8, 0), ball(2.8, snow, 0, 8.5, 0), box(0.5, 0.5, 1.6, cone, 0, 8.5, -1.9), tube(1.8, 2.2, rgb(50, 56, 78), 0, 10.4, 0) },
		presents = { hull = Vector3.new(7.4, 6, 3.4), box(3.4, 3.4, 3.4, red, -1.9, 1.7, 0), box(3.4, 3, 3.4, blue, 1.9, 1.5, 0), box(2.6, 2.6, 2.6, yellow, 0, 4.7, 0) },
		cones = { hull = Vector3.new(9.4, 3.6, 2.4), box(2.2, 0.5, 2.2, cone, -3.4, 0.25, 0), tube(3, 1.2, cone, -3.4, 2, 0), box(2.2, 0.5, 2.2, cone, 0, 0.25, 0), tube(3, 1.2, white, 0, 2, 0), box(2.2, 0.5, 2.2, cone, 3.4, 0.25, 0), tube(3, 1.2, cone, 3.4, 2, 0) },
		bins = { hull = Vector3.new(6.6, 5, 3), tube(4.4, 2.8, steel, -1.7, 2.2, 0), tube(4.4, 2.8, melon2, 1.7, 2.2, 0), tube(0.6, 3.1, white, 1.7, 4.7, 0) },
	}
	local BY_THEME = {
		meadow = { "hay", "melons", "boxes", "pins" },
		desert = { "barrels", "pots", "cactus", "boxes" },
		winter = { "snowman", "presents", "boxes", "pins" },
		city = { "cones", "bins", "boxes", "barrels" },
	}

	function makeLight(themeId, x, z, rng, parent)
		local names = BY_THEME[themeId] or BY_THEME.meadow
		local kind = KINDS[names[rng:NextInteger(1, #names)]]
		local base = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
		local hull = part({
			Name = "Hull",
			Size = kind.hull,
			CFrame = base * CFrame.new(0, kind.hull.Y / 2, 0),
			Transparency = 1,
			CastShadow = false,
			CanQuery = false,
		}, parent)
		local parts = { hull }
		for _, look in ipairs(kind) do
			table.insert(
				parts,
				part({
					Name = "LightPiece",
					Shape = look.Shape or Enum.PartType.Block,
					Size = look.Size,
					Color = look.Color,
					CFrame = base * look.at,
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					CanTouch = false,
					CanQuery = false,
				}, hull)
			)
		end
		hull:SetAttribute("Light", true)
		hull:AddTag("Obstacle")
		return parts, kind.hull.Y
	end
end

local function buildScenery(themeId)
	if sceneryFolder then
		sceneryFolder:Destroy()
	end
	sceneryFolder = Instance.new("Folder")
	sceneryFolder.Name = "Scenery"
	sceneryFolder.Parent = map
	destructibles = {}
	roadObstacles = {}
	local rng = Random.new()
	local minX = W / 2 + 16
	local maxX = GROUND_W / 2 - 20

	-- Земля, дорога й повітря в кольорах теми
	local theme = THEMES[themeId] or THEMES.meadow
	for _, ground in groundParts do
		ground.Color = theme.ground
		ground.Material = theme.groundMat
	end
	for _, road in roadParts do
		road.Color = theme.road
		road.Material = theme.roadMat
	end
	atmosphere.Color = theme.air
	atmosphere.Decay = theme.decay

	-- Дерева, кактуси, ялинки або ліхтарі
	local z = groundStart + 30
	while z < FINISH_Z + 100 do
		for _, side in { -1, 1 } do
			local x = side * rng:NextNumber(minX, maxX)
			local tz = z + rng:NextNumber(-18, 18)
			table.insert(destructibles, { z = tz, parts = theme.prop(x, tz, rng, sceneryFolder) })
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
		local wallColor = WALL_COLORS[rng:NextInteger(1, #WALL_COLORS)]
		local wallMat = Enum.Material.Brick
		local roofColor = ROOF_COLORS[rng:NextInteger(1, #ROOF_COLORS)]
		local roofMat = Enum.Material.Slate
		local flatRoof = false
		if themeId == "desert" then
			wallColor = Color3.fromRGB(222, 190, 140)
			wallMat = Enum.Material.Sandstone
			roofColor = Color3.fromRGB(186, 150, 104)
			roofMat = Enum.Material.Sandstone
			flatRoof = true
		elseif themeId == "winter" then
			roofColor = Color3.fromRGB(240, 246, 252)
			roofMat = Enum.Material.Snow
		elseif themeId == "city" then
			w, h, d = 28, rng:NextInteger(30, 62), 24
			wallColor = CITY_COLORS[rng:NextInteger(1, #CITY_COLORS)]
			wallMat = Enum.Material.Concrete
			roofColor = Color3.fromRGB(50, 52, 60)
			roofMat = Enum.Material.Metal
			flatRoof = true
		end
		local body = part({
			Name = "House",
			Size = Vector3.new(w, h, d),
			CFrame = CFrame.new(x, h / 2, hz),
			Color = wallColor,
			Material = wallMat,
		}, sceneryFolder)
		local roof
		if flatRoof then
			roof = part({
				Name = "Roof",
				Size = Vector3.new(w + 2, 1.5, d + 2),
				CFrame = CFrame.new(x, h + 0.75, hz),
				Color = roofColor,
				Material = roofMat,
			}, sceneryFolder)
		else
			local s = d / math.sqrt(2)
			roof = part({
				Name = "Roof",
				Size = Vector3.new(w + 2, s, s),
				CFrame = CFrame.new(x, h, hz) * CFrame.Angles(math.pi / 4, 0, 0),
				Color = roofColor,
				Material = roofMat,
			}, sceneryFolder)
		end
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

	-- Перешкоди на дорозі: їх треба оббігати
	z = START_Z + 225
	while z < FINISH_Z - 80 do
		for _ = 1, 2 do
			local oz = z + rng:NextNumber(-20, 20)
			local ox = rng:NextNumber(-W / 2 + 8, W / 2 - 8)
			local parts = makeObstacle(themeId, ox, oz, rng, sceneryFolder)
			table.insert(destructibles, { z = oz, parts = parts })
			parts[1]:AddTag("Obstacle") -- за міткою клієнт (Smash) знаходить, об що можна вдаритись
			table.insert(roadObstacles, { x = ox, z = oz, parts = parts })
		end
		z += Config.JUMP_BAR_STEP
	end

	-- Легкі речі: то одна, то дві поруч
	z = START_Z + 90
	local pair = false
	while z < FINISH_Z - 60 do
		local firstX = rng:NextNumber(-W / 2 + 8, W / 2 - 8)
		for i = 1, if pair then 2 else 1 do
			-- Друга стоїть на іншій половині дороги, щоб вони не злиплись
			local lx = if i == 1 then firstX elseif firstX > 0 then firstX - W / 2 else firstX + W / 2
			lx = math.clamp(lx, -W / 2 + 8, W / 2 - 8)
			local lz = z + rng:NextNumber(-14, 14)
			local parts, height = makeLight(themeId, lx, lz, rng, sceneryFolder)
			table.insert(destructibles, { z = lz, parts = parts, light = true })
			table.insert(roadObstacles, { x = lx, z = lz, parts = parts, light = true, height = height })
		end
		pair = not pair
		z += Config.LIGHT_STEP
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
		if item.light then
			-- З легких речей у повітря летять лише два шматки: багато деталей у польоті гальмують телефон
			local hull = item.parts[1]
			for i = 2, 3 do
				if item.parts[i] and hull.Parent and item.parts[i].Transparency < 1 then
					item.parts[i].Parent = sceneryFolder
				end
			end
			hull:Destroy()
		end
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

buildScenery("meadow")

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

local trailById, petById, worldById, trophyById, hatById = {}, {}, {}, {}, {}
for _, def in Config.TRAILS do
	trailById[def.id] = def
end
for _, def in Config.PETS do
	petById[def.id] = def
end
for _, def in Config.WORLDS do
	worldById[def.id] = def
end
for _, def in Config.TROPHIES do
	trophyById[def.id] = def
end
for _, def in Config.HATS do
	hatById[def.id] = def
end

local function listOf(set)
	local list = {}
	for id in set do
		table.insert(list, id)
	end
	return list
end

-- Множник приросту швидкості: кубки × переродження × улюбленець
local function multiplier(p)
	local s = stats[p]
	if not s then
		return 1
	end
	local pet = petById[s.petEquipped]
	return (1 + s.totalCups.Value * Config.CUP_MULT_BONUS)
		* (1 + s.rebirths.Value * Config.REBIRTH_BONUS)
		* (pet and pet.mult or 1)
end

local function refreshMult(p)
	p:SetAttribute("GainMult", multiplier(p)) -- HUD показує множник
end

----------------------------------------------------------------------
-- Площа трофеїв: три статуї в лобі. Поки трофея ніхто на сервері не має, статуя прозора й сіра, а на табличці ціна.
-- Щойно хтось купив, вона золота, з іменами власників, які зараз на сервері.
----------------------------------------------------------------------
local refreshPlaza
do
	local plaza = Instance.new("Folder")
	plaza.Name = "TrophyPlaza"
	plaza.Parent = map
	local PLAZA_X, STEP, TOP = -108, 30, 3 -- TOP — висота постаменту
	local GOLD, GRAY = Color3.fromRGB(255, 200, 50), Color3.fromRGB(150, 155, 170)
	local BALL, CYLINDER = Enum.PartType.Ball, Enum.PartType.Cylinder

	part({
		Name = "PlazaFloor",
		Size = Vector3.new(34, 0.3, 94),
		CFrame = CFrame.new(PLAZA_X, 0.15, 0),
		Color = Color3.fromRGB(200, 196, 186),
		Material = Enum.Material.Marble,
	}, plaza)

	-- Деталі статуй: розмір, зсув від верху постаменту, форма. Колір і прозорість міняє refreshPlaza.
	local BUILD = {
		cup = function(add)
			add(Vector3.new(1, 7, 7), CFrame.new(0, 0.5, 0) * UPRIGHT, CYLINDER)
			add(Vector3.new(4, 1.8, 1.8), CFrame.new(0, 3, 0) * UPRIGHT, CYLINDER)
			add(Vector3.new(7, 7, 7), CFrame.new(0, 7, 0), BALL)
			add(Vector3.new(5, 8, 8), CFrame.new(0, 9.5, 0) * UPRIGHT, CYLINDER)
			for _, side in { -1, 1 } do
				add(Vector3.new(1, 1, 2.4), CFrame.new(0, 11, side * 4.8))
				add(Vector3.new(1, 4, 1), CFrame.new(0, 9.3, side * 5.6))
				add(Vector3.new(1, 1, 2.4), CFrame.new(0, 7.7, side * 4.8))
			end
		end,
		tornado = function(add)
			for i = 0, 7 do
				local width = 2 + i * 1.3
				add(Vector3.new(1.5, width, width), CFrame.new(math.sin(i * 1.1) * 0.8, 0.8 + i * 1.7, math.cos(i * 1.1) * 0.8) * UPRIGHT, CYLINDER)
			end
		end,
		crown = function(add)
			add(Vector3.new(3.5, 10, 10), CFrame.new(0, 3, 0) * UPRIGHT, CYLINDER)
			for i = 0, 7 do
				local turn = CFrame.Angles(0, i * math.pi / 4, 0)
				add(Vector3.new(2.2, 5, 1), turn * CFrame.new(0, 6, 4.5))
				add(Vector3.new(1.8, 1.8, 1.8), turn * CFrame.new(0, 9.2, 4.5), BALL)
			end
		end,
	}

	local statues = {}
	for i, def in Config.TROPHIES do
		local base = CFrame.new(PLAZA_X, TOP, (i - (#Config.TROPHIES + 1) / 2) * STEP)
		part({
			Name = "TrophyStand",
			Size = Vector3.new(14, TOP, 14),
			CFrame = base * CFrame.new(0, -TOP / 2, 0),
			Color = Color3.fromRGB(60, 60, 70),
			Material = Enum.Material.Marble,
		}, plaza)
		local model = Instance.new("Model")
		model.Name = def.id
		model.Parent = plaza
		BUILD[def.id](function(size, offset, shape)
			part({ Name = "Statue", Shape = shape or Enum.PartType.Block, Size = size, CFrame = base * offset }, model)
		end)
		local sign = billboard("", base.Position + Vector3.new(0, 19, 0), Vector2.new(24, 6))
		statues[def.id] = { model = model, label = sign:FindFirstChildWhichIsA("TextLabel", true) }
	end

	function refreshPlaza()
		for _, def in Config.TROPHIES do
			local owners = {}
			for p, s in stats do
				if s.trophies[def.id] then
					table.insert(owners, p.Name)
				end
			end
			table.sort(owners)
			local owned = #owners > 0
			local statue = statues[def.id]
			for _, piece in statue.model:GetChildren() do
				piece.Color = if owned then GOLD else GRAY
				piece.Material = if owned then Enum.Material.Metal else Enum.Material.SmoothPlastic
				piece.Transparency = if owned then 0 else 0.7
			end
			statue.model:SetAttribute("Owned", owned)
			if statue.label then
				statue.label.Text = if owned
					then ("⭐ %s\n%s"):format(def.name, table.concat(owners, ", ", 1, math.min(3, #owners)))
					else ("🔒 %s\n%d 🏆 in the shop"):format(def.name, def.price)
			end
		end
	end
	refreshPlaza()
end

----------------------------------------------------------------------
-- Альбом наліпок: сервер вирішує, кому яка дісталась. Список id іде клієнту в атрибуті Stickers, малює Stickers.
----------------------------------------------------------------------
local stickerIndex = {} -- [id] = номер у Config.STICKERS
for i, def in Config.STICKERS do
	stickerIndex[def.id] = i
end

local function pushStickers(p, s)
	p:SetAttribute("Stickers", table.concat(listOf(s.stickers), ","))
end

local function stickerRowFull(s, row)
	for i = row * Config.STICKERS_PER_ROW + 1, (row + 1) * Config.STICKERS_PER_ROW do
		local def = Config.STICKERS[i]
		if def and not s.stickers[def.id] then
			return false
		end
	end
	return true
end

-- Повідомляє статистиці Roblox, що гравець уперше дійшов до кроку. Лише в опублікованій грі: зі Studio події не йдуть.
local function logStep(p, id)
	if RunService:IsStudio() then
		return
	end
	for _, funnel in Config.FUNNELS do
		for number, step in funnel.steps do
			if step[1] == id then
				-- Збій статистики не має зачепити гру
				pcall(function()
					if funnel.name == "Onboarding" then
						AnalyticsService:LogOnboardingFunnelStepEvent(p, number, step[2])
					else
						-- Номер сесії — сам гравець: лінійка в нього одна на все життя
						AnalyticsService:LogFunnelStepEvent(p, funnel.name, tostring(p.UserId), number, step[2])
					end
				end)
			end
		end
	end
end

-- Дає наліпки зі списку, яких гравець ще не має. Невідомі id (наприклад, подія без наліпки) пропускає.
local function award(p, ids)
	local s = stats[p]
	if not s then
		return
	end
	local fresh, fullRows = {}, 0
	for _, id in ids do
		local index = stickerIndex[id]
		if index and not s.stickers[id] then
			s.stickers[id] = true
			table.insert(fresh, Config.STICKERS[index])
			logStep(p, id)
			if stickerRowFull(s, (index - 1) // Config.STICKERS_PER_ROW) then
				fullRows += 1
			end
		end
	end
	if #fresh == 0 then
		return
	end
	pushStickers(p, s)
	sfxEvent:FireClient(p, "chime")
	local gold = Color3.fromRGB(255, 215, 60)
	if #fresh == 1 then
		notifyEvent:FireClient(p, ("📒 New sticker: %s!"):format(fresh[1].text), gold)
	else
		notifyEvent:FireClient(p, ("📒 New stickers: %d!"):format(#fresh), gold)
	end
	if fullRows > 0 then
		local cupsGain = fullRows * Config.STICKER_ROW_REWARD
		s.cups.Value += cupsGain
		s.totalCups.Value += cupsGain
		notifyEvent:FireClient(p, ("🎉 A full row of stickers! +%d 🏆"):format(cupsGain), gold)
	end
end

local stunnedUntil = {} -- [player] = час, до якого гравець сповільнений
local boostUntil = setmetatable({}, { __mode = "k" }) -- [player] = час, до якого діє прискорювач із траси
local boostFactor = setmetatable({}, { __mode = "k" }) -- [player] = у скільки разів він додає бігу
local shielded = setmetatable({}, { __mode = "k" }) -- [player] = true, поки щит із траси не витрачено

-- Невитрачений щит із собою в лобі не забирають: він зникає, щойно забіг для гравця скінчився
local function dropShield(p)
	if p.Parent and (p:GetAttribute("GemLeft") or 0) > 0 then
		p:SetAttribute("GemLeft", 0) -- заряди каменя теж лише на один забіг
	end
	if shielded[p] then
		shielded[p] = nil
		if p.Parent then
			p:SetAttribute("Shield", false)
		end
	end
end

local function applyWalkSpeed(p)
	local hum = getHumanoid(p)
	local s = stats[p]
	if hum and s then
		-- Швидкість бігу рахується з накачаної швидкості й бусту від одягненого сліду
		local ws = Config.walkSpeedFor(s.speed.Value, p:GetAttribute("TrailBoost") or 0)
		if (stunnedUntil[p] or 0) > os.clock() then
			ws *= Config.STUN_FACTOR
		elseif (boostUntil[p] or 0) > os.clock() then
			ws = math.min(Config.MAX_WALKSPEED, ws * (boostFactor[p] or Config.BOOST_FACTOR))
		end
		hum.WalkSpeed = ws
	end
end

-- Прискорення на кілька секунд: від прискорювача на трасі або ривок, коли торнадо зовсім близько
local function giveBoost(p, factor, seconds)
	boostUntil[p] = os.clock() + seconds
	boostFactor[p] = factor
	applyWalkSpeed(p)
	p:SetAttribute("Boosted", true)
	sfxEvent:FireClient(p, "gust")
	task.delay(seconds + 0.05, function()
		if p.Parent and (boostUntil[p] or 0) <= os.clock() then
			p:SetAttribute("Boosted", false)
			applyWalkSpeed(p)
		end
	end)
end

local function shieldSaves(p)
	if not shielded[p] then
		return false
	end
	-- Щит із траси забирає один удар на себе
	shielded[p] = nil
	p:SetAttribute("Shield", false)
	sfxEvent:FireClient(p, "chime")
	notifyEvent:FireClient(p, "🛡️ Your shield saved you!", Color3.fromRGB(120, 190, 255))
	award(p, { "block" })
	return true
end

-- Блискавка, смерч чи камінь сповільнюють гравця на кілька секунд
local function stun(p, seconds, text)
	if shieldSaves(p) then
		return
	end
	stunnedUntil[p] = os.clock() + seconds
	applyWalkSpeed(p)
	if text then
		notifyEvent:FireClient(p, text, Color3.fromRGB(255, 170, 60))
	end
	task.delay(seconds + 0.05, function()
		if p.Parent then
			applyWalkSpeed(p)
		end
	end)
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

----------------------------------------------------------------------
-- Щоденні завдання: три на день. Прогрес іде клієнту в атрибуті Quests (JSON), його показує HUD.
----------------------------------------------------------------------
local function questDay()
	return math.floor(os.time() / 86400)
end

local function newQuests(day)
	local list = {}
	for k = 0, 2 do
		local def = Config.QUESTS[(day + k * 2) % #Config.QUESTS + 1]
		table.insert(list, { def = def, progress = 0, done = false })
	end
	return list
end

-- Сьогоднішній прогрес відновлюється зі збережених даних, учорашній скидається
local function initQuests(s, data)
	local day = questDay()
	s.questDay = day
	s.quests = newQuests(day)
	if type(data) == "table" and data.questDay == day and type(data.questProgress) == "table" then
		for i, q in s.quests do
			q.progress = tonumber(data.questProgress[i]) or 0
			q.done = type(data.questDone) == "table" and data.questDone[i] == true
		end
	end
	s.questDirty = true
end

local function pushQuests(p, s)
	s.questDirty = false
	local list = {}
	for i, q in s.quests do
		list[i] = {
			text = q.def.text,
			goal = q.def.goal,
			progress = math.min(math.floor(q.progress), q.def.goal),
			done = q.done,
		}
	end
	p:SetAttribute("Quests", HttpService:JSONEncode(list))
end

local function questAdd(p, id, amount)
	local s = stats[p]
	if not s or not s.quests then
		return
	end
	if s.questDay ~= questDay() then
		s.questDay = questDay()
		s.quests = newQuests(s.questDay)
		s.questDirty = true
	end
	for _, q in s.quests do
		if q.def.id == id and not q.done then
			q.progress += amount
			s.questDirty = true
			if q.progress >= q.def.goal then
				q.done = true
				local allDone = true
				for _, other in s.quests do
					if not other.done then
						allDone = false
					end
				end
				s.cups.Value += Config.QUEST_REWARD
				s.totalCups.Value += Config.QUEST_REWARD
				sfxEvent:FireClient(p, "chime")
				notifyEvent:FireClient(
					p,
					("📋 Quest done: %s! +%d 🏆"):format(q.def.text, Config.QUEST_REWARD),
					Color3.fromRGB(140, 230, 140)
				)
				if allDone then
					s.cups.Value += Config.QUEST_ALL_BONUS
					s.totalCups.Value += Config.QUEST_ALL_BONUS
					notifyEvent:FireClient(
						p,
						("🎉 All of today's quests are done! +%d 🏆"):format(Config.QUEST_ALL_BONUS),
						Color3.fromRGB(255, 215, 60)
					)
				end
				refreshMult(p)
			end
		end
	end
end

----------------------------------------------------------------------
-- Подарунки за гру: час рахує сервер, а клієнт (Gifts) показує відлік за атрибутами GiftAt і Gifts
----------------------------------------------------------------------
local function nextGift(p, s)
	if s.giftDay ~= questDay() then
		s.giftDay = questDay()
		s.gifts = 0
	end
	-- Коли відкриється наступний, за спільним часом сервера. 0 — на сьогодні все.
	s.giftAt = if s.gifts < #Config.GIFTS then workspace:GetServerTimeNow() + Config.GIFT_MINUTES * 60 else 0
	p:SetAttribute("Gifts", s.gifts)
	p:SetAttribute("GiftAt", s.giftAt)
end

local function openGift(p, s)
	if s.giftAt == 0 then
		return false, "That is all for today. New gifts tomorrow!"
	elseif workspace:GetServerTimeNow() < s.giftAt then
		return false, "The gift is not ready yet"
	end
	-- Поки відлік ішов, могла початися нова доба: тоді це вже перший подарунок нового дня
	if s.giftDay ~= questDay() then
		s.giftDay = questDay()
		s.gifts = 0
	end
	s.gifts += 1
	local cupsGain = Config.GIFTS[s.gifts]
	s.cups.Value += cupsGain
	s.totalCups.Value += cupsGain
	nextGift(p, s)
	local text = ("🎁 A gift: +%d 🏆!"):format(cupsGain)
	sfxEvent:FireClient(p, "chime")
	notifyEvent:FireClient(p, text, Color3.fromRGB(120, 255, 170))
	return true, text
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
local store, topStore
pcall(function()
	store = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
	topStore = DataStoreService:GetOrderedDataStore("TornadoTop_v1") -- для таблиці найкращих
end)

-- Повертає дані й те, чи вдалося їх прочитати. Якщо не вдалося, прогрес цього разу не зберігаємо,
-- щоб не затерти справжнє збереження порожнім.
local function loadData(p)
	if not store then
		return nil, false
	end
	local ok, data = pcall(function()
		return store:GetAsync("u_" .. p.UserId)
	end)
	if not ok then
		warn("[TornadoEscape] Could not load data:", data)
		return nil, false
	end
	return data, true
end

local function saveData(p)
	local s = stats[p]
	if not store or not s or not s.canSave then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("u_" .. p.UserId, {
			speed = s.speed.Value,
			cups = s.cups.Value,
			totalCups = s.totalCups.Value,
			owned = listOf(s.owned),
			equipped = s.equipped,
			pets = listOf(s.pets),
			petEquipped = s.petEquipped,
			worlds = listOf(s.worlds),
			trophies = listOf(s.trophies),
			hats = listOf(s.hats),
			hatEquipped = s.hatEquipped,
			giftDay = s.giftDay,
			gifts = s.gifts,
			rebirths = s.rebirths.Value,
			dailyDay = s.dailyDay,
			dailyStreak = s.dailyStreak,
			tutorialDone = s.tutorialDone,
			questDay = s.questDay,
			questProgress = { s.quests[1].progress, s.quests[2].progress, s.quests[3].progress },
			questDone = { s.quests[1].done, s.quests[2].done, s.quests[3].done },
			stickers = listOf(s.stickers),
			bestTime = s.bestTime,
			bestMeters = s.bestMeters,
		})
		if topStore then
			topStore:SetAsync(tostring(p.UserId), s.totalCups.Value)
		end
	end)
	if not ok then
		warn("[TornadoEscape] Could not save data:", err)
	end
end

----------------------------------------------------------------------
-- Магазин слідів: купуються за кубки, слід тягнеться за гравцем
----------------------------------------------------------------------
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

----------------------------------------------------------------------
-- Улюбленці: модель із кількох деталей летить поруч із гравцем
----------------------------------------------------------------------
local function petPart(model, props)
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	p.Parent = model
	return p
end

local function makePet(def, cf)
	local model = Instance.new("Model")
	model.Name = "Pet"
	local body = petPart(model, {
		Name = "PetBody",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.2, 2.2, 2.2),
		Color = def.color,
		CFrame = cf,
	})
	model.PrimaryPart = body

	local function add(name, size, offset, color, shape, material)
		local p = petPart(model, { Name = name, Size = size, Color = color, CFrame = cf * offset })
		if shape then
			p.Shape = shape
		end
		if material then
			p.Material = material
		end
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = p
		weld.Parent = p
		return p
	end

	local BALL = Enum.PartType.Ball
	local black = Color3.fromRGB(25, 25, 30)
	local main, accent = def.color, def.accent
	-- Мордочка дивиться вперед (у бік -Z)
	add("PetHead", Vector3.new(1.7, 1.7, 1.7), CFrame.new(0, 0.9, -0.9), main, BALL)
	add("PetEye", Vector3.new(0.3, 0.3, 0.3), CFrame.new(-0.38, 1.1, -1.66), black, BALL)
	add("PetEye", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0.38, 1.1, -1.66), black, BALL)
	add("PetNose", Vector3.new(0.26, 0.26, 0.26), CFrame.new(0, 0.8, -1.74), accent, BALL)

	local kind = def.kind
	if kind == "dog" then
		add("PetEar", Vector3.new(0.4, 1, 0.7), CFrame.new(-0.85, 1, -0.9) * CFrame.Angles(0, 0, math.rad(-12)), accent)
		add("PetEar", Vector3.new(0.4, 1, 0.7), CFrame.new(0.85, 1, -0.9) * CFrame.Angles(0, 0, math.rad(12)), accent)
		add("PetTail", Vector3.new(0.3, 0.3, 1), CFrame.new(0, 0.5, 1.3) * CFrame.Angles(math.rad(40), 0, 0), accent)
	elseif kind == "cat" then
		add("PetEar", Vector3.new(0.5, 0.6, 0.3), CFrame.new(-0.5, 1.85, -0.9) * CFrame.Angles(0, 0, math.rad(20)), main)
		add("PetEar", Vector3.new(0.5, 0.6, 0.3), CFrame.new(0.5, 1.85, -0.9) * CFrame.Angles(0, 0, math.rad(-20)), main)
		add("PetTail", Vector3.new(0.28, 1.4, 0.28), CFrame.new(0, 0.9, 1.15) * CFrame.Angles(math.rad(-25), 0, 0), accent)
	elseif kind == "bunny" then
		add("PetEar", Vector3.new(0.4, 1.6, 0.25), CFrame.new(-0.4, 2.3, -0.8), main)
		add("PetEar", Vector3.new(0.4, 1.6, 0.25), CFrame.new(0.4, 2.3, -0.8), main)
		add("PetTail", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 0, 1.15), accent, BALL)
	elseif kind == "dragon" then
		add("PetHorn", Vector3.new(0.25, 0.7, 0.25), CFrame.new(-0.45, 1.9, -0.7) * CFrame.Angles(math.rad(20), 0, 0), accent)
		add("PetHorn", Vector3.new(0.25, 0.7, 0.25), CFrame.new(0.45, 1.9, -0.7) * CFrame.Angles(math.rad(20), 0, 0), accent)
		add("PetWing", Vector3.new(1.8, 0.15, 1.2), CFrame.new(-1.6, 0.9, 0.2) * CFrame.Angles(0, 0, math.rad(-25)), accent)
		add("PetWing", Vector3.new(1.8, 0.15, 1.2), CFrame.new(1.6, 0.9, 0.2) * CFrame.Angles(0, 0, math.rad(25)), accent)
		add("PetTail", Vector3.new(0.4, 0.4, 1.6), CFrame.new(0, -0.2, 1.6), main)
	elseif kind == "unicorn" then
		local gold = Color3.fromRGB(255, 220, 90)
		add("PetHorn", Vector3.new(0.3, 1.2, 0.3), CFrame.new(0, 2.2, -1.2) * CFrame.Angles(math.rad(-20), 0, 0), gold, nil, Enum.Material.Neon)
		add("PetMane", Vector3.new(0.4, 1.3, 1.2), CFrame.new(0, 1.5, -0.2), accent)
		add("PetEar", Vector3.new(0.3, 0.5, 0.25), CFrame.new(-0.5, 1.85, -0.8), main)
		add("PetEar", Vector3.new(0.3, 0.5, 0.25), CFrame.new(0.5, 1.85, -0.8), main)
		add("PetTail", Vector3.new(0.4, 1.3, 0.4), CFrame.new(0, 0.3, 1.3) * CFrame.Angles(math.rad(-35), 0, 0), accent)
	end
	return model, body
end

local PET_OFFSET = Vector3.new(3, 0.6, 3.2) -- праворуч і трохи позаду гравця

local function applyPet(p)
	local s = stats[p]
	if not s then
		return
	end
	refreshMult(p)
	local char = p.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local oldPet = char:FindFirstChild("Pet")
	if oldPet then
		oldPet:Destroy()
	end
	local oldSpot = root:FindFirstChild("PetSpot")
	if oldSpot then
		oldSpot:Destroy()
	end
	local def = petById[s.petEquipped]
	if not def then
		return
	end

	local spot = Instance.new("Attachment")
	spot.Name = "PetSpot"
	spot.Position = PET_OFFSET
	spot.Parent = root

	local model, body = makePet(def, root.CFrame * CFrame.new(PET_OFFSET))
	local grip = Instance.new("Attachment")
	grip.Name = "Grip"
	grip.Parent = body
	local move = Instance.new("AlignPosition")
	move.Attachment0 = grip
	move.Attachment1 = spot
	move.MaxForce = 1e6
	move.MaxVelocity = 1e5
	move.Responsiveness = 200
	move.Parent = body
	local turn = Instance.new("AlignOrientation")
	turn.Attachment0 = grip
	turn.Attachment1 = spot
	turn.MaxTorque = 1e6
	turn.Responsiveness = 60
	turn.Parent = body
	model.Parent = char
	pcall(function()
		body:SetNetworkOwner(p) -- рухає клієнт гравця, тому улюбленець не відстає
	end)
end

----------------------------------------------------------------------
-- Капелюхи: такі самі, як у торнадо. Дістаються за втечу від торнадо потрібного рівня.
----------------------------------------------------------------------
local function applyHat(p)
	local s = stats[p]
	local char = p.Character
	local head = char and char:FindFirstChild("Head")
	if not s or not head then
		return
	end
	local old = char:FindFirstChild("WornHat")
	if old then
		old:Destroy()
	end
	if not hatById[s.hatEquipped] then
		return
	end
	local model = Instance.new("Model")
	model.Name = "WornHat"
	-- Трохи більший за голову, щоб зачіска не стирчала крізь капелюх
	for _, piece in Hats.build(s.hatEquipped, math.clamp(head.Size.Y * 0.6, 0.5, 1.2), model) do
		piece.part.CFrame = head.CFrame * piece.offset
		piece.part.Anchored = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = piece.part
		weld.Parent = piece.part
	end
	model.Parent = char
end

-- Втік від торнадо в капелюсі — маєш такий самий. Найновіший одягається одразу.
local function earnHats(p, level)
	local s = stats[p]
	if not s then
		return
	end
	local newest = nil
	for _, def in Config.HATS do
		if level >= def.level and not s.hats[def.id] then
			s.hats[def.id] = true
			newest = def
		end
	end
	if newest then
		s.hatEquipped = newest.id
		applyHat(p)
		notifyEvent:FireClient(p, ("🎩 New hat: %s!"):format(newest.name), Color3.fromRGB(255, 215, 60))
	end
end

----------------------------------------------------------------------
-- Магазин: сліди, улюбленці, світи й переродження
----------------------------------------------------------------------
local function shopState(s, ok, message)
	return {
		ok = ok,
		message = message,
		cups = s.cups.Value,
		owned = listOf(s.owned),
		equipped = s.equipped,
		pets = listOf(s.pets),
		petEquipped = s.petEquipped,
		worlds = listOf(s.worlds),
		trophies = listOf(s.trophies),
		hats = listOf(s.hats),
		hatEquipped = s.hatEquipped,
		rebirths = s.rebirths.Value,
		speed = s.speed.Value,
		rebirthNeed = Config.rebirthNeed(s.rebirths.Value),
	}
end

local function tryBuy(p, s, def, set)
	if not def then
		return false, "No such item"
	elseif set[def.id] then
		return false, "Already bought"
	elseif s.cups.Value < def.price then
		return false, ("Not enough cups: you need %d 🏆"):format(def.price)
	end
	s.cups.Value -= def.price
	set[def.id] = true
	sfxEvent:FireClient(p, "buy")
	award(p, { "buy" })
	task.spawn(saveData, p)
	return true, ("Bought: %s"):format(def.name)
end

shopRemote.OnServerInvoke = function(p, action, id)
	local s = stats[p]
	if not s then
		return {
			ok = false,
			message = "Still loading your data",
			cups = 0,
			owned = {},
			equipped = "",
			pets = {},
			petEquipped = "",
			worlds = {},
			trophies = {},
			hats = {},
			hatEquipped = "",
			rebirths = 0,
			speed = 0,
			rebirthNeed = Config.rebirthNeed(0),
		}
	end
	if type(id) ~= "string" then
		id = ""
	end

	if action == "gift" then
		local ok, text = openGift(p, s)
		return shopState(s, ok, text)
	elseif action == "buy" then
		local ok, text = tryBuy(p, s, trailById[id], s.owned)
		if ok then
			s.equipped = id
			applyTrail(p)
		end
		return shopState(s, ok, text)
	elseif action == "equip" then
		if not trailById[id] or not s.owned[id] then
			return shopState(s, false, "Buy this trail first")
		end
		s.equipped = id
		applyTrail(p)
		return shopState(s, true, ("Wearing: %s"):format(trailById[id].name))
	elseif action == "unequip" then
		s.equipped = ""
		applyTrail(p)
		return shopState(s, true, "Trail taken off")
	elseif action == "buyPet" then
		local ok, text = tryBuy(p, s, petById[id], s.pets)
		if ok then
			s.petEquipped = id
			applyPet(p)
		end
		return shopState(s, ok, text)
	elseif action == "equipPet" then
		if not petById[id] or not s.pets[id] then
			return shopState(s, false, "Buy this pet first")
		end
		s.petEquipped = id
		applyPet(p)
		return shopState(s, true, ("Running with you: %s"):format(petById[id].name))
	elseif action == "unequipPet" then
		s.petEquipped = ""
		applyPet(p)
		return shopState(s, true, "Your pet is resting")
	elseif action == "buyWorld" then
		local ok, text = tryBuy(p, s, worldById[id], s.worlds)
		if ok then
			text = ("You bought the %s world! Its treadmills are in the lobby"):format(worldById[id].name)
		end
		return shopState(s, ok, text)
	elseif action == "buyTrophy" then
		local ok, text = tryBuy(p, s, trophyById[id], s.trophies)
		if ok then
			text = ("Your statue is in the lobby: %s"):format(trophyById[id].name)
			refreshPlaza()
		end
		return shopState(s, ok, text)
	elseif action == "equipHat" then
		if not hatById[id] or not s.hats[id] then
			return shopState(s, false, "Escape a stronger tornado to get this hat")
		end
		s.hatEquipped = id
		applyHat(p)
		return shopState(s, true, ("Wearing: %s"):format(hatById[id].name))
	elseif action == "unequipHat" then
		s.hatEquipped = ""
		applyHat(p)
		return shopState(s, true, "Hat taken off")
	elseif action == "rebirth" then
		local need = Config.rebirthNeed(s.rebirths.Value)
		if s.speed.Value < need then
			return shopState(s, false, ("You need %d ⚡ speed"):format(need))
		end
		s.rebirths.Value += 1
		s.speed.Value = 0
		-- Швидкість почалася з нуля, тож старий рекорд був би недосяжним: привид теж починає спочатку
		s.bestTime = 0
		p:SetAttribute("BestTime", 0)
		s.bestMeters = 0
		p:SetAttribute("BestMeters", 0)
		refreshMult(p)
		sfxEvent:FireClient(p, "chime")
		award(p, { "rebirth" })
		task.spawn(saveData, p)
		return shopState(s, true, ("Rebirth %d! Your speed grows even faster"):format(s.rebirths.Value))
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
	speed.Name = "Speed"
	speed.Parent = leaderstats
	local cups = Instance.new("IntValue")
	cups.Name = "Cups"
	cups.Parent = leaderstats

	-- Усі зароблені кубки (і витрачені теж): від них залежить множник швидкості
	local totalCups = Instance.new("IntValue")
	totalCups.Name = "TotalCups"

	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"

	local owned, pets, worlds, trophies, hats, stickers = {}, {}, {}, {}, {}, {}
	local equipped, petEquipped, hatEquipped = "", "", ""
	local dailyDay, dailyStreak = 0, 0
	local bestTime = 0 -- найшвидша втеча в секундах, 0 — ще не втікав
	local bestMeters = 0 -- докуди гравець добігав найдалі, у студах від старту; 0 — ще не бігав
	local data, loaded = loadData(p)
	if type(data) == "table" then
		rebirths.Value = tonumber(data.rebirths) or 0
		dailyDay = tonumber(data.dailyDay) or 0
		dailyStreak = tonumber(data.dailyStreak) or 0
		if type(data.pets) == "table" then
			for _, id in data.pets do
				if petById[id] then
					pets[id] = true
				end
			end
		end
		if type(data.petEquipped) == "string" and pets[data.petEquipped] then
			petEquipped = data.petEquipped
		end
		if type(data.trophies) == "table" then
			for _, id in data.trophies do
				if trophyById[id] then
					trophies[id] = true
				end
			end
		end
		if type(data.hats) == "table" then
			for _, id in data.hats do
				if hatById[id] then
					hats[id] = true
				end
			end
		end
		if type(data.hatEquipped) == "string" and hats[data.hatEquipped] then
			hatEquipped = data.hatEquipped
		end
		if type(data.worlds) == "table" then
			for _, id in data.worlds do
				if worldById[id] then
					worlds[id] = true
				end
			end
		end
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
		bestTime = math.max(0, tonumber(data.bestTime) or 0)
		bestMeters = math.clamp(math.floor(tonumber(data.bestMeters) or 0), 0, Config.TRACK_LENGTH)
		-- Хто втікав ще до появи рекорду відстані, той уже пробіг усю трасу
		if bestTime > 0 then
			bestMeters = Config.TRACK_LENGTH
		end
		if type(data.stickers) == "table" then
			for _, id in data.stickers do
				if stickerIndex[id] then
					stickers[id] = true
				end
			end
		end
		-- Хто грав до появи альбому, той одразу має наліпки за покупки й переродження
		if next(owned) or next(pets) or next(worlds) then
			stickers.buy = true
		end
		if rebirths.Value > 0 then
			stickers.rebirth = true
		end
	end
	if not p.Parent then
		return
	end
	-- Новачок бачить підказку. Хто її вже пройшов, тому вона не потрібна. Хто вийшов посеред навчання,
	-- бачить її знову з першого кроку (правило в Config.tutorialFinished).
	local tutorialDone = type(data) == "table"
		and Config.tutorialFinished(data.tutorialDone, totalCups.Value, speed.Value, rebirths.Value)

	local s = {
		speed = speed,
		cups = cups,
		totalCups = totalCups,
		rebirths = rebirths,
		owned = owned,
		equipped = equipped,
		pets = pets,
		petEquipped = petEquipped,
		worlds = worlds,
		trophies = trophies,
		hats = hats,
		hatEquipped = hatEquipped,
		giftDay = 0,
		gifts = 0,
		giftAt = 0,
		stickers = stickers,
		bestTime = bestTime,
		bestMeters = bestMeters,
		dailyDay = dailyDay,
		dailyStreak = dailyStreak,
		canSave = loaded,
		tutorialDone = tutorialDone,
		trainTicks = 0,
		combo = 0, -- комбо тренування в ритм
		lastBeat = 0,
		comboBeat = 0,
	}
	initQuests(s, data)
	if type(data) == "table" then
		s.giftDay = tonumber(data.giftDay) or 0
		s.gifts = math.clamp(tonumber(data.gifts) or 0, 0, #Config.GIFTS)
	end
	stats[p] = s
	if loaded and type(data) ~= "table" then
		logStep(p, "join") -- збережених даних ще немає, отже, це перший вхід у гру
	end
	nextGift(p, s)
	refreshPlaza()
	pushStickers(p, s)
	p:SetAttribute("BestTime", bestTime) -- клієнт малює привида з цим часом (Ghost)
	p:SetAttribute("BestMeters", bestMeters) -- клієнт ставить прапорець на смужці забігу (HUD)
	p:SetAttribute("TutorialStep", if tutorialDone then 0 else 1)
	totalCups.Parent = p
	rebirths.Parent = p
	leaderstats.Parent = p
	refreshMult(p)
	speed.Changed:Connect(function()
		applyWalkSpeed(p)
	end)
	totalCups.Changed:Connect(function()
		refreshMult(p)
	end)
	rebirths.Changed:Connect(function()
		refreshMult(p)
	end)

	-- У тесті в Studio збереження немає, тому одразу даємо кубки й швидкість, щоб можна було все спробувати
	if RunService:IsStudio() and not loaded then
		cups.Value += 300
		totalCups.Value += 300
		speed.Value += 3000
	end

	-- Щоденна нагорода: за кожен день поспіль більша
	local today = math.floor(os.time() / 86400)
	if s.dailyDay ~= today then
		s.dailyStreak = if s.dailyDay == today - 1 then math.min(s.dailyStreak + 1, Config.DAILY_MAX_STREAK) else 1
		s.dailyDay = today
		local cupsGain = s.dailyStreak * Config.DAILY_CUPS_PER_DAY
		local speedGain = s.dailyStreak * Config.DAILY_SPEED_PER_DAY
		cups.Value += cupsGain
		totalCups.Value += cupsGain
		speed.Value += speedGain
		task.delay(6, function()
			if p.Parent then
				notifyEvent:FireClient(
					p,
					("🎁 Daily reward, day %d: +%d 🏆, +%d ⚡"):format(s.dailyStreak, cupsGain, speedGain),
					Color3.fromRGB(120, 255, 170)
				)
				sfxEvent:FireClient(p, "chime")
			end
		end)
	end
	p:SetAttribute("DailyStreak", s.dailyStreak) -- календар показує, який сьогодні день поспіль
	if store and not loaded and not RunService:IsStudio() then
		task.delay(10, function()
			if p.Parent then
				notifyEvent:FireClient(
					p,
					"⚠️ Saving is not working right now: this visit's progress will not be saved",
					Color3.fromRGB(255, 170, 60)
				)
			end
		end)
	end

	local function onCharacter(char)
		local hum = char:WaitForChild("Humanoid")
		applyWalkSpeed(p)
		char:WaitForChild("HumanoidRootPart")
		applyTrail(p)
		applyPet(p)
		char:WaitForChild("Head", 10)
		applyHat(p)
		hum.Died:Connect(function()
			if participants[p] == "running" then
				participants[p] = "dead"
			end
		end)
	end
	p.CharacterAdded:Connect(onCharacter)
	p.CharacterAppearanceLoaded:Connect(function()
		applyHat(p) -- тепер голова має справжній розмір
	end)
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
	refreshPlaza()
	participants[p] = nil
	stunnedUntil[p] = nil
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
		for p, s in stats do
			if s.giftAt == 0 and s.giftDay ~= questDay() then
				nextGift(p, s) -- настала нова доба, а гравець ще тут
			end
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

local function makeTreadmill(x, z, world, railColor)
	local model = Instance.new("Model")
	model.Name = "Treadmill"
	if world then
		model:SetAttribute("World", world.id) -- стрілка для новачка веде лише до звичайних доріжок
	end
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
			Color = railColor or Color3.fromRGB(200, 60, 60),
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
	local idleText = if world then ("%s ×%d\n+⚡"):format(world.icon, world.mult) else "🏃 STAND\n+⚡"
	label.Text = idleText
	label.Parent = screen

	table.insert(treadmills, { x = x, z = z, belt = belt, label = label, speed = 0, world = world, idleText = idleText })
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

-- Бігові доріжки світів: стоять на своїх майданчиках і качають у кілька разів швидше.
-- Працюють лише для тих, хто купив цей світ у магазині.
local WORLD_LOOK = {
	desert = { floor = Color3.fromRGB(214, 186, 120), material = Enum.Material.Sand, rail = Color3.fromRGB(230, 160, 60) },
	winter = { floor = Color3.fromRGB(236, 241, 248), material = Enum.Material.Snow, rail = Color3.fromRGB(90, 190, 255) },
	city = { floor = Color3.fromRGB(70, 74, 82), material = Enum.Material.Asphalt, rail = Color3.fromRGB(170, 90, 255) },
}
for i, def in Config.WORLDS do
	local look = WORLD_LOOK[def.id]
	local cx, cz = (i - 2) * 120, -120
	part({
		Name = "WorldPad",
		Size = Vector3.new(64, 0.3, 44),
		CFrame = CFrame.new(cx, 0.15, cz),
		Color = look.floor,
		Material = look.material,
	})
	billboard(
		("%s %s\nspeed ×%d · %d 🏆 in the shop"):format(def.icon, def.name, def.mult, def.price),
		Vector3.new(cx, 17, cz + 4),
		Vector2.new(40, 9)
	)
	for k = -1, 1 do
		makeTreadmill(cx + k * 16, cz, def, look.rail)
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

local lockNotice = setmetatable({}, { __mode = "k" }) -- щоб не засипати гравця підказками про закритий світ

----------------------------------------------------------------------
-- Підказка новачку. Крок веде сервер в атрибуті TutorialStep, а HUD лише показує текст і стрілку:
-- 1 — іди на бігову доріжку, 2 — тренуйся, 3 — тікай у забігу, 4 — магазин, 0 — навчання пройдено
----------------------------------------------------------------------
local TUTORIAL_TRAIN_TICKS = 12 -- скільки тактів по RUN_TICK треба простояти на доріжці (6 секунд)

local function setTutorialStep(p, step)
	if p:GetAttribute("TutorialStep") ~= step then
		p:SetAttribute("TutorialStep", step)
	end
end

local function tutorialTrain(p, s, training)
	local step = p:GetAttribute("TutorialStep")
	if step ~= 1 and step ~= 2 then
		return
	end
	if training then
		s.trainTicks += 1
		p:SetAttribute("TutorialProgress", math.min(1, s.trainTicks / TUTORIAL_TRAIN_TICKS))
		setTutorialStep(p, if s.trainTicks >= TUTORIAL_TRAIN_TICKS then 3 else 2)
	elseif step == 2 then
		setTutorialStep(p, 1)
	end
end

-- Перший забіг після тренування (втік чи спіймали) завершує навчання
local function tutorialRaced(p)
	local s = stats[p]
	if not s or p:GetAttribute("TutorialStep") ~= 3 then
		return
	end
	s.tutorialDone = true
	setTutorialStep(p, 4)
	task.delay(14, function()
		if p.Parent and p:GetAttribute("TutorialStep") == 4 then
			setTutorialStep(p, 0)
		end
	end)
end

----------------------------------------------------------------------
-- Тренування в ритм: удар щоразу, коли час сервера кратний BEAT_PERIOD. Влучив — комбо росте
-- (до COMBO_MAX) і множить приріст на доріжці, схибив або пропустив два удари — комбо згорає.
----------------------------------------------------------------------
local function setCombo(p, s, value)
	s.combo = value
	if p:GetAttribute("Combo") ~= value then
		p:SetAttribute("Combo", value)
	end
end

local function currentBeat()
	return math.floor(workspace:GetServerTimeNow() / Config.BEAT_PERIOD + 0.5)
end

trainEvent.OnServerEvent:Connect(function(p)
	local s = stats[p]
	if not s or not p:GetAttribute("Training") then
		return
	end
	local beat = currentBeat()
	if beat == s.lastBeat then
		return -- на цей удар уже тиснули, тож просто клацати без упину не допоможе
	end
	s.lastBeat = beat
	local offset = workspace:GetServerTimeNow() - beat * Config.BEAT_PERIOD
	-- Запас 0.25 с на мережу: натискання доходить до сервера трохи пізніше
	if offset >= -Config.BEAT_WINDOW and offset <= Config.BEAT_WINDOW + 0.25 then
		setCombo(p, s, math.min(Config.COMBO_MAX, s.combo + 1))
		s.comboBeat = beat
		if s.combo == Config.COMBO_MAX then
			questAdd(p, "combo", 1)
			award(p, { "combo" })
		end
	else
		setCombo(p, s, 0)
	end
end)

-- Приріст швидкості: на біговій доріжці досить просто стояти, за звичайний біг дається трохи
task.spawn(function()
	while true do
		task.wait(Config.RUN_TICK)
		local wanted = {} -- [treadmill] = швидкість стрічки
		local earned = {}
		local locked = {}
		for p, s in stats do
			local hum = getHumanoid(p)
			local root = getRoot(p)
			local tm = root and findTreadmill(root.Position)
			-- Кого торнадо спіймало, той після повернення в лобі тренується на доріжці одразу,
			-- а не чекає, доки добіжать інші
			if hum and root and hum.Health > 0 and (participants[p] ~= "dead" or tm) then
				local v = root.AssemblyLinearVelocity
				local training = false
				if tm then
					-- Іти не треба: стрічка лише намальована рухомою і гравця не зносить
					wanted[tm] = math.max(wanted[tm] or 0, hum.WalkSpeed)
					local world = tm.world
					if world and not s.worlds[world.id] then
						locked[tm] = true
						local now = os.clock()
						if (lockNotice[p] or 0) < now then
							lockNotice[p] = now + 6
							notifyEvent:FireClient(
								p,
								("🔒 %s world: buy it in the shop for %d 🏆"):format(world.name, world.price),
								Color3.fromRGB(255, 200, 90)
							)
						end
					else
						local comboMult = 1 + Config.COMBO_BONUS * s.combo
						earned[tm] = addSpeed(p, Config.TREADMILL_GAIN * (world and world.mult or 1) * comboMult)
						training = true
						questAdd(p, "train", Config.RUN_TICK)
						award(p, { "train" })
					end
				elseif Vector3.new(v.X, 0, v.Z).Magnitude > 4 then
					addSpeed(p, Config.RUN_GAIN)
				end
				if not s.tutorialDone then
					tutorialTrain(p, s, training)
				end
				local onTreadmill = tm ~= nil
				if p:GetAttribute("OnTreadmill") ~= onTreadmill then
					p:SetAttribute("OnTreadmill", onTreadmill) -- клієнт вмикає анімацію бігу
				end
				if p:GetAttribute("Training") ~= training then
					p:SetAttribute("Training", training) -- клієнт показує смужку ритму
				end
				if s.combo > 0 and (not training or currentBeat() - s.comboBeat >= 3) then
					setCombo(p, s, 0)
				end
			else
				if p:GetAttribute("OnTreadmill") then
					p:SetAttribute("OnTreadmill", false)
				end
				if p:GetAttribute("Training") then
					p:SetAttribute("Training", false)
				end
				if s.combo > 0 then
					setCombo(p, s, 0)
				end
			end
			if s.questDirty then
				pushQuests(p, s)
			end
		end
		for _, tm in treadmills do
			local speed = wanted[tm] or 0
			if speed ~= tm.speed then
				tm.speed = speed
				tm.belt:SetAttribute("BeltSpeed", speed) -- клієнт рухає смужки з цією швидкістю
			end
			local text = tm.idleText
			if earned[tm] then
				text = ("+%d ⚡"):format(earned[tm])
			elseif locked[tm] then
				text = ("🔒 %d 🏆"):format(tm.world.price)
			end
			if tm.label.Text ~= text then
				tm.label.Text = text
			end
		end
	end
end)

----------------------------------------------------------------------
-- Таблиця найкращих гравців у лобі
----------------------------------------------------------------------
local boardTitle, boardLabel
do
	local board = part({
		Name = "TopBoard",
		Size = Vector3.new(34, 22, 1),
		CFrame = CFrame.lookAt(Vector3.new(-100, 13, 100), Vector3.new(0, 13, 0)),
		Color = Color3.fromRGB(24, 24, 34),
		Material = Enum.Material.SmoothPlastic,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.CanvasSize = Vector2.new(680, 440)
	gui.Parent = board
	boardTitle = Instance.new("TextLabel")
	boardTitle.Name = "Title"
	boardTitle.Size = UDim2.new(1, 0, 0, 44)
	boardTitle.BackgroundTransparency = 1
	boardTitle.Font = Enum.Font.GothamBold
	boardTitle.TextSize = 30
	boardTitle.TextColor3 = Color3.new(1, 1, 1)
	boardTitle.Text = "🏆 TOP PLAYERS"
	boardTitle.Parent = gui
	boardLabel = Instance.new("TextLabel")
	boardLabel.Name = "Rows"
	boardLabel.AutoLocalize = false
	boardLabel.Position = UDim2.fromOffset(0, 70)
	boardLabel.Size = UDim2.new(1, 0, 1, -70)
	boardLabel.BackgroundTransparency = 1
	boardLabel.Font = Enum.Font.GothamBold
	boardLabel.TextSize = 30
	boardLabel.TextColor3 = Color3.new(1, 1, 1)
	boardLabel.TextYAlignment = Enum.TextYAlignment.Top
	boardLabel.Parent = gui
end

local nameCache = {}
local function nameOf(userId)
	if not nameCache[userId] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		nameCache[userId] = if ok then name else ("Player %d"):format(userId)
	end
	return nameCache[userId]
end

local function refreshBoard()
	local rows = {}
	if topStore then
		pcall(function()
			local page = topStore:GetSortedAsync(false, 10):GetCurrentPage()
			for _, entry in page do
				table.insert(rows, { name = nameOf(tonumber(entry.key) or 0), cups = entry.value })
			end
		end)
	end
	local title = "🏆 TOP PLAYERS"
	if #rows == 0 then
		-- Поки загальної таблиці немає, показуємо тих, хто зараз на сервері
		title = "🏆 TOP ON THIS SERVER"
		for p, s in stats do
			table.insert(rows, { name = p.Name, cups = s.totalCups.Value })
		end
		table.sort(rows, function(a, b)
			return a.cups > b.cups
		end)
	end
	boardTitle.Text = title
	local lines = {}
	for i = 1, math.min(10, #rows) do
		table.insert(lines, ("%d. %s — %d 🏆"):format(i, rows[i].name, rows[i].cups))
	end
	boardLabel.Text = table.concat(lines, "\n")
end

task.spawn(function()
	task.wait(8)
	while true do
		refreshBoard()
		task.wait(60)
	end
end)

----------------------------------------------------------------------
-- Події забігу: гроза, вітер, каміння, малі смерчі
----------------------------------------------------------------------
local hazardFolder
local goldenRound = false
local roundEvent = "none" -- подія поточного забігу
local roundCount = 0 -- скільки гравців стартувало
local roundPlace = 0 -- скільки вже фінішувало, разом із ботами (для медалі)
local roundRealPlace = 0 -- скільки фінішувало гравців (для кубків за перше місце)
local roundBots = {} -- боти-бігуни поточного забігу
local roundResults = {} -- [player] = рядок таблиці результатів, щойно забіг для гравця скінчився
local PLACE_MEDALS = { "🥇 1st place!", "🥈 2nd place!", "🥉 3rd place!" }

local function lightningStrike(x, z)
	local folder = hazardFolder
	local mark = part({
		Name = "StrikeMark",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 22, 22),
		CFrame = CFrame.new(x, 0.2, z) * UPRIGHT,
		Color = Color3.fromRGB(255, 50, 50),
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		CanCollide = false,
		CanQuery = false,
	}, folder)
	task.wait(0.9)
	if not mark.Parent then
		return
	end
	mark:Destroy()
	local bolt = part({
		Name = "Bolt",
		Size = Vector3.new(3, 220, 3),
		CFrame = CFrame.new(x, 110, z),
		Color = Color3.fromRGB(255, 250, 190),
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
	}, folder)
	Debris:AddItem(bolt, 0.25)
	sfxEvent:FireAllClients("thunder")
	for p, state in participants do
		local root = state == "running" and getRoot(p)
		if root and Vector3.new(root.Position.X - x, 0, root.Position.Z - z).Magnitude < 12 then
			stun(p, 1.6, "⚡ Lightning! You are slowed down")
		end
	end
end

local function dropRock(x, z)
	local size = math.random(6, 9)
	local rock = part({
		Name = "FallingRock",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		CFrame = CFrame.new(x, 110, z),
		Color = Color3.fromRGB(110, 104, 100),
		Material = Enum.Material.Slate,
		Anchored = false,
	}, hazardFolder)
	rock.AssemblyLinearVelocity = Vector3.new(0, -70, 0)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. Config.SOUNDS.rock
	sound.RollOffMaxDistance = 300
	sound.Parent = rock
	local landed = false
	local bruised = {}
	rock.Touched:Connect(function(other)
		if not landed then
			landed = true
			sound:Play()
		end
		local p = Players:GetPlayerFromCharacter(other.Parent)
		if p and not bruised[p] and participants[p] == "running" and rock.AssemblyLinearVelocity.Y < -25 then
			bruised[p] = true
			stun(p, 1.2, "☄️ A rock hit you!")
		end
	end)
	Debris:AddItem(rock, 10)
end

local function spawnTwister(z, level)
	local dir = if math.random() < 0.5 then -1 else 1
	local model = Instance.new("Model")
	model.Name = "MiniTwister"
	local segs = {}
	for i = 1, 8 do
		local r = 3 + i * 1.5
		segs[i] = part({
			Name = "Seg",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(4, r * 2, r * 2),
			CFrame = CFrame.new(0, -200, z),
			Color = Color3.fromRGB(150, 150, 160),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.45,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		}, model)
	end
	model.Parent = hazardFolder
	return { x = -dir * (W / 2 + 10), z = z, dir = dir, t = 0, segs = segs, model = model, speedX = 26 + level, hit = {} }
end

-- Повертає false, коли смерч перетнув трасу й зник
local function updateTwister(tw, dt)
	tw.t += dt
	tw.x += tw.dir * tw.speedX * dt
	for i, seg in tw.segs do
		local sway = math.sin(tw.t * 4 + i * 0.5) * i * 0.35
		seg.CFrame = CFrame.new(tw.x + sway, (i - 0.5) * 4, tw.z) * CFrame.Angles(0, tw.t * 6 + i, 0) * UPRIGHT
	end
	for p, state in participants do
		if state == "running" and not tw.hit[p] then
			local root = getRoot(p)
			if root and math.abs(root.Position.X - tw.x) < 9 and math.abs(root.Position.Z - tw.z) < 9 then
				tw.hit[p] = true
				stun(p, 2, "🌪️ A little twister spun you around!")
			end
		end
	end
	if math.abs(tw.x) > W / 2 + 14 then
		tw.model:Destroy()
		return false
	end
	return true
end

local EVENT_WEIGHTS = {
	{ "none", 28 },
	{ "lightning", 15 },
	{ "wind", 14 },
	{ "debris", 14 },
	{ "twister", 12 },
	{ "fog", 8 },
	{ "golden", 9 },
}

local function pickEvent()
	local total = 0
	for _, entry in EVENT_WEIGHTS do
		total += entry[2]
	end
	local roll = math.random() * total
	for _, entry in EVENT_WEIGHTS do
		roll -= entry[2]
		if roll <= 0 then
			return entry[1]
		end
	end
	return "none"
end

-- Тема траси: луг або один зі світів, які купив хтось із гравців на сервері
local lastTheme = "meadow"
local function pickTheme()
	local pool = { "meadow" }
	for _, def in Config.WORLDS do
		for _, s in stats do
			if s.worlds[def.id] then
				table.insert(pool, def.id)
				break
			end
		end
	end
	if #pool == 1 then
		return pool[1]
	end
	local choice
	repeat
		choice = pool[math.random(#pool)]
	until choice ~= lastTheme
	return choice
end

----------------------------------------------------------------------
-- Раунди
----------------------------------------------------------------------
----------------------------------------------------------------------
-- Бонуси на трасі: прискорювач і камінь (кожному гравцеві по разу), щит і кубок (дістаються першому)
----------------------------------------------------------------------
local PICKUP_LOOK = {
	boost = { name = "BoostPad", icon = "⚡", color = Color3.fromRGB(90, 255, 130) },
	shield = { name = "ShieldPickup", icon = "🛡️", color = Color3.fromRGB(90, 170, 255) },
	cup = { name = "CupPickup", icon = "🏆", color = Color3.fromRGB(255, 205, 60) },
	gem = { name = "GemPickup", icon = "💎", color = Color3.fromRGB(255, 59, 48) },
}

local function makePickup(kind, x, z, gem)
	local look = PICKUP_LOOK[kind]
	local item = part({
		Name = look.name,
		Color = if gem then gem.color else look.color,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		CastShadow = false,
	}, hazardFolder)
	if kind == "boost" then
		item.Size = Vector3.new(10, 0.3, 8)
		item.CFrame = CFrame.new(x, 0.2, z)
	elseif kind == "gem" then
		item.Size = Vector3.new(4.5, 4.5, 4.5)
		item.CFrame = CFrame.new(x, 5, z) * CFrame.Angles(math.rad(45), 0, math.rad(35))
		-- Стовп світла, щоб камінь було видно здалеку
		part({
			Name = "GemBeam",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(46, 3.4, 3.4),
			CFrame = CFrame.new(x, 23, z) * UPRIGHT,
			Color = item.Color,
			Material = Enum.Material.Neon,
			Transparency = 0.72,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			CastShadow = false,
		}, item)
		item:SetAttribute("Gem", gem.id)
		item:AddTag("GemPickup") -- клієнт (Smash) його крутить
	else
		item.Shape = Enum.PartType.Ball
		item.Size = Vector3.new(4, 4, 4)
		item.Transparency = 0.2
		item.CFrame = CFrame.new(x, 4, z)
	end
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(5, 5)
	sign.StudsOffset = Vector3.new(0, 5, 0)
	sign.MaxDistance = 450
	sign.Parent = item
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Text = if gem then gem.icon else look.icon
	label.Parent = sign
	return { kind = kind, x = x, z = z, part = item, used = {}, gem = gem }
end

-- Чи стоїть важка перешкода (ящик, скеля, брила, машина) просто на цьому місці або впритул до нього
local function crateAt(x, z)
	for _, obstacle in roadObstacles do
		if
			not obstacle.light
			and math.abs(obstacle.x - x) < Config.PICKUP_CLEAR_SIDE
			and math.abs(obstacle.z - z) < Config.PICKUP_CLEAR_ALONG
		then
			return true
		end
	end
	return false
end

-- Випадкова смуга для бонуса, де він не опиниться під ящиком. skip — номер смуги, яку брати не можна.
-- Якщо зайняті всі, бере будь-яку: бонусів на трасі має бути стільки ж, як завжди.
local function freeLane(lanes, z, skip: number?)
	local free, any = {}, {}
	for i, x in lanes do
		if i ~= skip then
			table.insert(any, i)
			if not crateAt(x, z) then
				table.insert(free, i)
			end
		end
	end
	local pool = if #free > 0 then free else any
	return pool[math.random(#pool)]
end

local function spawnPickups()
	local list = {}
	local lanes = { -28, 0, 28 }
	local n = 0
	for z = START_Z + 200, FINISH_Z - 150, Config.PICKUP_STEP do
		n += 1
		local lane = freeLane(lanes, z)
		table.insert(list, makePickup("boost", lanes[lane], z))
		if n % 3 == 0 then
			local other = freeLane(lanes, z + 40, lane) -- інша смуга, ніж у прискорювача
			table.insert(list, makePickup("shield", lanes[other], z + 40))
		end
	end
	-- У кожному ряду три різні камені: гравець обирає
	for _, far in Config.GEM_SPOTS do
		local bag = table.clone(Config.GEMS)
		for _, x in lanes do
			table.insert(list, makePickup("gem", x, START_Z + far, table.remove(bag, math.random(#bag))))
		end
	end
	for _ = 1, Config.TRACK_CUPS do
		local side = if math.random() < 0.5 then -1 else 1
		local z = math.random(START_Z + 300, FINISH_Z - 200)
		for _ = 1, 5 do -- кубок теж не ховаємо за ящиком: шукаємо інше місце
			if not crateAt(side * 38, z) then
				break
			end
			z = math.random(START_Z + 300, FINISH_Z - 200)
		end
		table.insert(list, makePickup("cup", side * 38, z))
	end
	return list
end

-- fromZ — де гравець був минулого кадру: швидкий бігун не проскочить бонус між кадрами
local function collectPickups(list, p, root, fromZ)
	local pos = root.Position
	if pos.Y > 14 then
		return
	end
	for _, item in list do
		if
			not item.gone
			and not item.used[p]
			and item.z >= fromZ - 5
			and item.z <= pos.Z + 5
			and math.abs(pos.X - item.x) < (if item.kind == "gem" then 14.5 else 7) -- повз камінь важко пробігти
			-- Хто вже має щит, другого не бере: він лишається тим, хто біжить позаду
			and not (item.kind == "shield" and shielded[p])
		then
			if item.kind == "boost" then
				item.used[p] = true
				giveBoost(p, Config.BOOST_FACTOR, Config.BOOST_TIME)
				award(p, { "boost" })
			elseif item.kind == "gem" then
				-- Камінь лишається на місці для інших, але з ряду можна взяти лише один
				for _, other in list do
					if other.kind == "gem" and other.z == item.z then
						other.used[p] = true
					end
				end
				p:SetAttribute("Gem", item.gem.id)
				p:SetAttribute("GemLeft", Config.GEM_CHARGES)
				sfxEvent:FireClient(p, "chime")
				notifyEvent:FireClient(p, item.gem.note, item.gem.color)
			else
				item.gone = true
				item.part:Destroy()
				sfxEvent:FireClient(p, "chime")
				if item.kind == "shield" then
					shielded[p] = true
					p:SetAttribute("Shield", true)
					award(p, { "shield" })
				else
					local s = stats[p]
					if s then
						s.cups.Value += 1
						s.totalCups.Value += 1
					end
					notifyEvent:FireClient(p, "🏆 +1 cup on the track!", Color3.fromRGB(255, 215, 60))
					award(p, { "trackcup" })
				end
			end
			if item.kind ~= "gem" then -- камінь дістається всім, тож у завдання не рахується
				questAdd(p, "pickups", 1)
			end
		end
	end
end

----------------------------------------------------------------------
-- Боти-бігуни: коли гравців у забігу мало, поруч біжать прості фігурки, щоб було кого обганяти.
-- Вони нічого не забирають у гравців: не беруть бонусів, не отримують кубків і не міняють рівень торнадо.
-- Сервер рухає лише тулуб, решта деталей приварена до нього.
----------------------------------------------------------------------
local BOT_LANES = { -14, 14, -41 } -- між смугами прискорювачів, щоб фігурка їх не затуляла
local BOT_BODY_Y = 3.1 -- висота тулуба, коли ноги стоять на дорозі

local function makeBot(def, x, z)
	local model = Instance.new("Model")
	model.Name = "BotRunner"
	local bodyCF = CFrame.new(x, BOT_BODY_Y, z)
	local body = part({
		Name = "BotBody",
		Size = Vector3.new(2.4, 2.2, 1.4),
		CFrame = bodyCF,
		Color = def.color,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	}, model)
	model.PrimaryPart = body

	local function add(name, size, offset, color)
		local p = part({
			Name = name,
			Size = size,
			CFrame = bodyCF * offset,
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			Anchored = false,
			Massless = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		}, model)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = p
		weld.Parent = p
		return p
	end

	local head = add("BotHead", Vector3.new(2, 2, 2), CFrame.new(0, 2.1, 0), def.color)
	add("BotLeg", Vector3.new(1, 2, 1), CFrame.new(-0.65, -2.1, 0), def.accent)
	add("BotLeg", Vector3.new(1, 2, 1), CFrame.new(0.65, -2.1, 0), def.accent)
	add("BotArm", Vector3.new(0.7, 2, 0.7), CFrame.new(-1.55, 0, 0), def.accent)
	add("BotArm", Vector3.new(0.7, 2, 0.7), CFrame.new(1.55, 0, 0), def.accent)

	-- Замість обличчя й імені: великий значок над головою, його видно здалеку й ззаду
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(4.5, 4.5)
	sign.StudsOffset = Vector3.new(0, 3.4, 0)
	sign.MaxDistance = 500
	sign.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Text = def.icon
	label.Parent = sign
	return model, body
end

-- Що бот перестрибує на своїй смузі: перешкоди, які стоять на його шляху
local function botHurdles(x)
	local list = {}
	for _, obstacle in roadObstacles do
		if math.abs(obstacle.x - x) < 10.5 then -- половина машини, половина бота й те, як він хитається
			table.insert(list, { z = obstacle.z, height = if obstacle.light then obstacle.height + 1 else 10 })
		end
	end
	table.sort(list, function(a, b)
		return a.z < b.z
	end)
	return list
end

local function spawnBots(runners)
	roundBots = {}
	local want = math.min(#Config.BOTS, Config.BOT_FILL_TO - #runners)
	if want <= 0 then
		return
	end
	-- Боти рівняються на середню швидкість бігу гравців цього забігу
	local sum = 0
	for _, p in runners do
		local s = stats[p]
		sum += Config.walkSpeedFor(if s then s.speed.Value else 0, p:GetAttribute("TrailBoost") or 0)
	end
	local pace = sum / #runners
	for i = 1, want do
		local def = Config.BOTS[i]
		local x = BOT_LANES[(i - 1) % #BOT_LANES + 1]
		local z = START_Z + 8
		local model, body = makeBot(def, x, z)
		model.Parent = hazardFolder
		table.insert(roundBots, {
			model = model,
			body = body,
			x = x,
			z = z,
			speed = math.min(Config.MAX_WALKSPEED, pace * def.pace),
			icon = def.icon,
			parkZ = FINISH_Z + 24 + i * 8, -- де бот зупиняється за фінішем
			hurdles = botHurdles(x),
			nextHurdle = 1,
			t = 0,
			delay = 0.1 + math.random() * 0.4, -- стартує не всі разом, як живі бігуни
			phase = math.random() * 6,
			state = "running",
		})
	end
end

-- tz — де зараз торнадо. Бота, якого воно наздогнало, підкидає, як дерева й будинки.
local function updateBots(dt, tz)
	for _, bot in roundBots do
		if bot.state == "caught" then
			continue
		end
		bot.t += dt
		local moving = false
		if bot.state == "running" then
			if bot.t > bot.delay then
				bot.z += bot.speed * (1 + 0.05 * math.sin(bot.t * 0.9 + bot.phase)) * dt
				moving = true
			end
			if bot.z < tz + Config.TORNADO_RADIUS then
				bot.state = "caught"
				bot.body.Anchored = false
				bot.body.AssemblyLinearVelocity = Vector3.new(math.random(-50, 50), math.random(110, 170), math.random(0, 60))
				bot.body.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6))
				Debris:AddItem(bot.model, 5)
				continue
			elseif bot.z >= FINISH_Z then
				bot.state = "finished"
				roundPlace += 1
				bot.order, bot.time = roundPlace, bot.t
			end
		elseif bot.z < bot.parkZ then
			-- Після фінішу добігає до свого місця біля кубка й стає
			bot.z = math.min(bot.parkZ, bot.z + bot.speed * dt)
			moving = true
		end

		-- Стрибок: дуга над найближчими перешкодами
		local reach = math.clamp(bot.speed * 0.22, 9, 22)
		local hurdles = bot.hurdles
		while bot.nextHurdle <= #hurdles and hurdles[bot.nextHurdle].z < bot.z - reach do
			bot.nextHurdle += 1
		end
		local hop = 0
		for i = bot.nextHurdle, #hurdles do
			local d = (hurdles[i].z - bot.z) / reach
			if d >= 1 then
				break
			end
			hop = math.max(hop, hurdles[i].height * (1 - d * d))
		end
		local bob = if moving then math.abs(math.sin(bot.t * 9 + bot.phase)) * 0.5 else 0
		local sway = if moving then math.sin(bot.t * 1.3 + bot.phase) * 1.5 else 0
		local lean = if moving then math.rad(12) else 0
		bot.body.CFrame = CFrame.new(bot.x + sway, BOT_BODY_Y + hop + bob, bot.z) * CFrame.Angles(lean, 0, 0)
	end
end

-- Рекорд відстані: докуди гравець добігав найдалі. Це мета для тих, кого торнадо поки що щоразу наздоганяє.
-- Повертає true, коли побито старий рекорд (перший забіг ще не рекорд, бо порівнювати нема з чим).
local function recordMeters(p, meters)
	local s = stats[p]
	if not s or meters <= s.bestMeters or p:GetAttribute("AdminFly") then
		return false -- політ адміна рекордом не рахується
	end
	local beaten = s.bestMeters > 0
	s.bestMeters = meters
	p:SetAttribute("BestMeters", meters)
	return beaten
end

local function catchPlayer(p, hum, root)
	participants[p] = "dead"
	dropShield(p)
	local dist = math.clamp(math.floor(root.Position.Z - START_Z), 0, Config.TRACK_LENGTH)
	local record = recordMeters(p, dist)
	roundResults[p] = { meters = dist, record = record }
	local bonus = addSpeed(p, math.floor(dist / Config.DISTANCE_PER_BONUS))
	flungEvent:FireClient(p, Vector3.new(math.random(-70, 70), 170, math.random(-30, 60)))
	sfxEvent:FireClient(p, "caught")
	notifyEvent:FireClient(p, ("The tornado caught you! +%d ⚡ for %d m"):format(bonus, dist), Color3.fromRGB(255, 90, 90))
	if record then
		notifyEvent:FireClient(p, ("⭐ New best run: %d m!"):format(dist), Color3.fromRGB(150, 225, 255))
	end
	tutorialRaced(p)
	questAdd(p, "meters", dist)
	award(p, { "race" })
	task.delay(2, function()
		if hum.Parent and hum.Health > 0 then
			hum.Health = 0
		end
	end)
end

-- Гравець збив перешкоду. Удар одразу малює його клієнт (Smash), а сервер перевіряє, чи гравець справді поруч,
-- прибирає перешкоду для всіх і рахує заряди каменя та щит.
do
	-- Прибирає перешкоду для всіх. power — яка сила спрацювала ("" — звичайний удар, "pin" — збила крижана брила).
	local function smash(item, p, power, rainbow)
		item.smashed = true
		for _, piece in item.parts do
			piece.CanCollide = false
		end
		smashEvent:FireAllClients(item.parts[1], p, power, rainbow)
		task.delay(0.6, function() -- клієнти вже показали свою копію, що летить
			for _, piece in item.parts do
				piece.Transparency = 1
			end
		end)
	end

	-- Крижана брила ковзає вперед і збиває все, що стоїть на її смузі, коли доїде
	local function slide(from, p, walkSpeed)
		local speed = Config.iceSpeed(walkSpeed)
		for _, item in roadObstacles do
			local gap = item.z - from.z
			if item ~= from and not item.smashed and gap > 3 and gap < Config.ICE_RANGE and math.abs(item.x - from.x) < 11 then
				task.delay(gap / speed, function()
					if not item.smashed and item.parts[1].Parent and p.Parent then
						smash(item, p, "pin", false)
					end
				end)
			end
		end
	end

	smashEvent.OnServerEvent:Connect(function(p, main)
		local root = getRoot(p)
		local hum = getHumanoid(p)
		if participants[p] ~= "running" or typeof(main) ~= "Instance" or not root or not hum then
			return
		end
		local item
		for _, obstacle in roadObstacles do
			if obstacle.parts[1] == main then
				item = obstacle
				break
			end
		end
		if not item or item.smashed or not main.Parent then
			return
		end
		local reach = Config.SMASH_REACH + hum.WalkSpeed * 0.5 -- поки повідомлення летить, швидкий бігун уже далеко
		if (Vector3.new(item.x, 0, item.z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude > reach then
			return
		end
		local charges = p:GetAttribute("GemLeft") or 0
		local gem = p:GetAttribute("Gem")
		local power = ""
		if not item.light then
			if charges > 0 and type(gem) == "string" then
				power = Config.gemPower(gem, item.parts[1].Position.Z)
				p:SetAttribute("GemLeft", charges - 1)
			else
				shieldSaves(p)
			end
		end
		smash(item, p, power, power ~= "" and gem == "rainbow")
		if power == "ice" then
			slide(item, p, hum.WalkSpeed)
		end
	end)
end

-- Рекорд часу: наступного забігу поруч побіжить привид із цим часом
local function recordTime(p, elapsed)
	local s = stats[p]
	if not s or p:GetAttribute("AdminFly") then
		return -- політ адміна рекордом не рахується
	end
	local seconds = math.max(0.1, math.floor(elapsed * 10 + 0.5) / 10)
	if s.bestTime > 0 and seconds >= s.bestTime then
		return
	end
	if roundResults[p] then
		roundResults[p].record = s.bestTime > 0 -- перша втеча ще не рекорд, бо порівнювати нема з чим
	end
	local note = if s.bestTime > 0
		then ("⭐ New record: %.1f s!"):format(seconds)
		else ("⭐ Your time: %.1f s. Beat it next time!"):format(seconds)
	s.bestTime = seconds
	p:SetAttribute("BestTime", seconds)
	notifyEvent:FireClient(p, note, Color3.fromRGB(150, 225, 255))
end

----------------------------------------------------------------------
-- Друзі на сервері: поки поруч є друг із Roblox, кожна втеча дає ще Config.FRIEND_CUPS кубків
----------------------------------------------------------------------
local friendsHere = {} -- [player] = { [друг] = true }

local function setFriend(p, friend)
	friendsHere[p] = friendsHere[p] or {}
	if friendsHere[p][friend] then
		return
	end
	friendsHere[p][friend] = true
	p:SetAttribute("FriendHere", true) -- вікно подарунків показує, що бонус діє
	sfxEvent:FireClient(p, "chime")
	notifyEvent:FireClient(
		p,
		("🤝 Your friend %s is here! +%d 🏆 for every escape"):format(friend.Name, Config.FRIEND_CUPS),
		Color3.fromRGB(140, 230, 140)
	)
end

local function findFriends(p)
	for _ = 1, 3 do -- запит до Roblox інколи не вдається, тож пробуємо ще
		local ok, list = pcall(function()
			return p:GetFriendsInServerAsync()
		end)
		if not p.Parent then
			return
		end
		if ok then
			for _, friend in list do
				if friend.Parent == Players then
					setFriend(p, friend)
					setFriend(friend, p)
				end
			end
			return
		end
		task.wait(10)
	end
end

local function welcomeFriends(p)
	task.wait(8) -- після щоденної нагороди, щоб повідомлення не злились
	if p.Parent then
		findFriends(p)
	end
end
Players.PlayerAdded:Connect(welcomeFriends)
for _, p in Players:GetPlayers() do
	task.spawn(welcomeFriends, p)
end

Players.PlayerRemoving:Connect(function(p)
	friendsHere[p] = nil
	for other, list in friendsHere do
		if list[p] then
			list[p] = nil
			if not next(list) then
				other:SetAttribute("FriendHere", false)
			end
		end
	end
end)

local function finishPlayer(p, elapsed)
	participants[p] = "finished"
	dropShield(p)
	-- Кубки за втечу від торнадо: що сильніше торнадо, то більше кубків. У золотому забігу вдвічі більше.
	local s = stats[p]
	local cupsGain = levelValue.Value * Config.CUPS_PER_LEVEL * (goldenRound and 2 or 1)
	-- Місця рахуються, коли біжать хоча б двоє, і боти теж займають місця: обігнав бота — маєш медаль.
	-- Більше кубків за перше місце дають лише тоді, коли гравців хоча б двоє: боти цін не міняють.
	roundPlace += 1
	roundRealPlace += 1
	local medal = nil
	if roundCount >= 2 and roundRealPlace == 1 then
		cupsGain = math.ceil(cupsGain * (1 + Config.PLACE_BONUS))
	end
	if roundCount + #roundBots >= 2 then
		medal = PLACE_MEDALS[roundPlace]
	end
	if s then
		s.cups.Value += cupsGain
		s.totalCups.Value += cupsGain
	end
	-- Хто втік, той пробіг усю трасу: метри рахуються йому так само, як спійманому, і ще бонус за фініш.
	-- Інакше на перших рівнях за втечу давали менше швидкості, ніж тому, кого торнадо спіймало біля фінішу.
	local trackBonus = math.floor(Config.TRACK_LENGTH / Config.DISTANCE_PER_BONUS)
	local bonus = addSpeed(p, Config.FINISH_BONUS * levelValue.Value + trackBonus)
	sfxEvent:FireClient(p, "win")
	local note = if medal
		then ("%s 🏆 You escaped the tornado! +%d 🏆, +%d ⚡"):format(medal, cupsGain, bonus)
		else ("🏆 You escaped the tornado! +%d 🏆, +%d ⚡"):format(cupsGain, bonus)
	notifyEvent:FireClient(
		p,
		note,
		Color3.fromRGB(255, 215, 60)
	)
	local withFriend = s ~= nil and p:GetAttribute("FriendHere") == true
	roundResults[p] = {
		order = roundPlace,
		time = elapsed,
		meters = Config.TRACK_LENGTH,
		cups = cupsGain + (if withFriend then Config.FRIEND_CUPS else 0),
	}
	if s and withFriend then
		s.cups.Value += Config.FRIEND_CUPS
		s.totalCups.Value += Config.FRIEND_CUPS
		notifyEvent:FireClient(p, ("🤝 Playing with a friend: +%d 🏆"):format(Config.FRIEND_CUPS), Color3.fromRGB(140, 230, 140))
	end
	recordTime(p, elapsed)
	recordMeters(p, Config.TRACK_LENGTH) -- втік, отже, пробіг усю трасу: далі мета вже привид із найкращим часом
	tutorialRaced(p)
	questAdd(p, "win", 1)
	questAdd(p, "meters", Config.TRACK_LENGTH)
	if roundEvent ~= "none" then
		questAdd(p, "event", 1)
	end
	local earned = { "race", "escape", "event_" .. roundEvent, "theme_" .. lastTheme }
	if medal and roundPlace == 1 then
		table.insert(earned, "first")
	end
	if levelValue.Value >= 5 then
		table.insert(earned, "level5")
	end
	award(p, earned)
	earnHats(p, levelValue.Value)
	task.delay(1.5, function()
		if p.Parent then
			teleport(p, lobbyPos())
		end
	end)
end

-- Таблиця результатів: спершу ті, хто добіг, за місцем, далі решта за відстанню. Клієнт (Results) показує її учасникам.
local resultsNumber = 0
local function publishResults(lastZ)
	local rows = {}
	local function metersAt(z)
		return math.clamp(math.floor((z or START_Z) - START_Z), 0, Config.TRACK_LENGTH)
	end
	for p in participants do
		if p.Parent then
			local result = roundResults[p] or { meters = metersAt(lastZ[p]) }
			table.insert(rows, {
				id = p.UserId,
				name = p.Name,
				order = result.order,
				time = result.time and math.floor(result.time * 10 + 0.5) / 10,
				meters = result.meters,
				cups = result.cups,
				record = result.record,
			})
		end
	end
	for _, bot in roundBots do
		table.insert(rows, {
			name = bot.icon,
			order = bot.order,
			time = bot.time and math.floor(bot.time * 10 + 0.5) / 10,
			meters = metersAt(bot.z),
		})
	end
	table.sort(rows, function(a, b)
		if a.order and b.order then
			return a.order < b.order
		elseif a.order or b.order then
			return a.order ~= nil
		end
		return a.meters > b.meters
	end)
	resultsNumber += 1 -- щоб два однакові забіги поспіль теж показались
	ReplicatedStorage:SetAttribute("Results", HttpService:JSONEncode({ number = resultsNumber, rows = rows }))
end

local function runRound()
	-- Хто стоїть на біговій доріжці, той пропускає забіг і тренується далі
	local runners = {}
	for _, p in Players:GetPlayers() do
		local hum = getHumanoid(p)
		local root = getRoot(p)
		if hum and root and hum.Health > 0 and stats[p] and not findTreadmill(root.Position) then
			table.insert(runners, p)
		end
	end
	local count = #runners
	if count == 0 then
		return
	end

	-- Тема траси й подія забігу. Адмін може задати їх командами /theme і /event.
	local themeId = ReplicatedStorage:GetAttribute("ForceTheme")
	if type(themeId) ~= "string" or not THEMES[themeId] then
		themeId = pickTheme()
	end
	lastTheme = themeId
	local event = ReplicatedStorage:GetAttribute("ForceEvent")
	if type(event) ~= "string" or (event ~= "none" and not Config.EVENTS[event]) then
		event = pickEvent()
	end
	goldenRound = event == "golden"
	roundEvent = event
	roundCount = count
	roundPlace = 0
	roundRealPlace = 0

	buildScenery(themeId)
	if hazardFolder then
		hazardFolder:Destroy()
	end
	hazardFolder = Instance.new("Folder")
	hazardFolder.Name = "Hazards"
	hazardFolder.Parent = map
	local pickups = spawnPickups()
	local lastZ = {} -- [player] = де гравець був минулого кадру
	local closeCalled = {} -- [player] = true, коли ривок від торнадо в цьому забігу вже був

	participants = {}
	roundResults = {}
	local half = math.floor(W / 2) - 8
	for _, p in runners do
		participants[p] = "running"
		p:SetAttribute("GemLeft", 0)
		teleport(p, Vector3.new(math.random(-half, half), 4, START_Z + math.random(2, 14)))
		roundStartEvent:FireClient(p)
		-- Хто ще не втікав, тому перед стартом нагадуємо, докуди він добігав найдалі
		local best = if stats[p] then stats[p].bestMeters else 0
		if best > 0 and best < Config.TRACK_LENGTH then
			notifyEvent:FireClient(p, ("🚩 Your best run: %d m. Beat it!"):format(best), Color3.fromRGB(150, 225, 255))
		end
	end
	spawnBots(runners)

	local theme = THEMES[themeId]
	local info = if event ~= "none"
		then ("%s %s track  ·  %s"):format(theme.icon, theme.name, Config.EVENTS[event])
		else ("%s %s track"):format(theme.icon, theme.name)
	roundInfo.Value = info
	ReplicatedStorage:SetAttribute("RoundEvent", event)

	setGate(true)
	local level = levelValue.Value
	local tornadoStats = Config.tornadoStats(level)
	local speed = tornadoStats.start
	local tz = START_Z - Config.TORNADO_START_GAP
	local t = 0
	updateTornado(tz, t)
	tornado.Parent = workspace
	destroyUpTo(tz + Config.TORNADO_RADIUS)

	-- Відлік: торнадо крутиться на місці
	for i = 3, 1, -1 do
		status:SetAttribute("Seconds", i)
		status:SetAttribute("Phase", "countdown")
		status.Value = ("Level %d · Get ready... %d"):format(level, i)
		sfxEvent:FireAllClients("beep")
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
	local nextHazard = 2.5
	local twisters = {}
	while true do
		local dt = RunService.Heartbeat:Wait()
		t += dt
		elapsed += dt
		speed = math.min(tornadoStats.max, speed + tornadoStats.accel * dt)
		tz += speed * dt
		updateTornado(tz, t)
		destroyUpTo(tz + Config.TORNADO_RADIUS)

		local running = 0
		local alive = {}
		for p, state in participants do
			if state == "running" then
				local hum = getHumanoid(p)
				local root = getRoot(p)
				if not p.Parent or not hum or not root or hum.Health <= 0 or root.Position.Y < -40 then
					participants[p] = "dead"
					dropShield(p)
				elseif root.Position.Z >= FINISH_Z then
					finishPlayer(p, elapsed)
				elseif root.Position.Z < tz + Config.TORNADO_RADIUS then
					catchPlayer(p, hum, root)
				else
					running += 1
					table.insert(alive, { p = p, hum = hum, root = root })
					collectPickups(pickups, p, root, lastZ[p] or root.Position.Z)
					lastZ[p] = root.Position.Z
					-- Торнадо ось-ось наздожене: раз за забіг бігун сам робить ривок.
					-- Поки діє прискорювач чи сповільнення, ривок чекає, щоб не згоріти даремно.
					local now = os.clock()
					if
						not closeCalled[p]
						and root.Position.Z - (tz + Config.TORNADO_RADIUS) < Config.CLOSE_CALL_GAP
						and (boostUntil[p] or 0) <= now
						and (stunnedUntil[p] or 0) <= now
					then
						closeCalled[p] = true
						giveBoost(p, Config.CLOSE_CALL_FACTOR, Config.CLOSE_CALL_TIME)
						notifyEvent:FireClient(p, "💨 The tornado is close! Speed burst!", Color3.fromRGB(120, 230, 255))
					end
				end
			elseif state == "dead" then
				-- Хто сам скинув персонажа посеред забігу, того вибуття помітив обробник Died, а не цей цикл:
				-- щит і заряди каменя забираємо тут, щоб позначка не висіла в лобі до кінця забігу
				dropShield(p)
			end
		end
		updateBots(dt, tz)

		-- Небезпеки події з'являються попереду випадкового гравця, який ще біжить
		if elapsed >= nextHazard and #alive > 0 then
			local target = alive[math.random(#alive)]
			local pos = target.root.Position
			local lead = target.hum.WalkSpeed
			if event == "lightning" then
				nextHazard = elapsed + 1.1 + math.random() * 1.2
				local z = pos.Z + lead * 0.9 + math.random(-8, 30)
				if z < FINISH_Z - 10 then
					local x = math.clamp(pos.X + math.random(-14, 14), -W / 2 + 8, W / 2 - 8)
					task.spawn(lightningStrike, x, z)
				end
			elseif event == "debris" then
				nextHazard = elapsed + 0.5 + math.random() * 0.6
				local z = pos.Z + lead * 1.3 + math.random(0, 90)
				if z < FINISH_Z - 10 then
					dropRock(math.random(-half, half), z)
				end
			elseif event == "wind" then
				nextHazard = elapsed + 2.6 + math.random() * 2
				local push = (if math.random() < 0.5 then -1 else 1) * (55 + level * 3)
				for _, runner in alive do
					gustEvent:FireClient(runner.p, push)
					sfxEvent:FireClient(runner.p, "gust")
				end
			elseif event == "twister" then
				nextHazard = elapsed + 3 + math.random() * 2.5
				local z = pos.Z + lead * 1.6 + math.random(40, 160)
				if z < FINISH_Z - 20 then
					table.insert(twisters, spawnTwister(z, level))
				end
			else
				nextHazard = math.huge
			end
		end
		for i = #twisters, 1, -1 do
			if not updateTwister(twisters[i], dt) then
				table.remove(twisters, i)
			end
		end

		local text = ("🌪️ RUN! Tornado speed: %d · Running: %d"):format(math.floor(speed), running)
		if text ~= lastStatus then
			lastStatus = text
			status:SetAttribute("Phase", "race")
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

	local shown, problem = pcall(publishResults, lastZ) -- збій таблиці не має зупиняти забіги
	if not shown then
		warn("[TornadoEscape] Results table failed:", problem)
	end
	status:SetAttribute("Phase", "results")
	-- Рівень росте, коли втекла хоча б половина, і падає, коли не втік ніхто
	if winners > 0 and winners * 2 >= count then
		levelValue.Value += 1
		status.Value = ("%d of %d escaped! The tornado gets stronger..."):format(winners, count)
	elseif winners > 0 then
		status.Value = ("%d of %d escaped. The tornado level stays the same"):format(winners, count)
	else
		levelValue.Value = math.max(1, levelValue.Value - 1)
		status.Value = "The tornado caught everyone! Train more 💪"
	end
	goldenRound = false
	roundEvent = "none"
	for p in participants do
		dropShield(p) -- на випадок, коли забіг скінчився за часом або гравець загинув не від торнадо
	end
	roundInfo.Value = ""
	ReplicatedStorage:SetAttribute("RoundEvent", "none")
	for _, tw in twisters do
		tw.model:Destroy()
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
		updateBots(dt, tz)
	end
	tornado.Parent = nil
	participants = {}
	roundBots = {}
	if hazardFolder then
		hazardFolder:Destroy()
		hazardFolder = nil
	end
end

while true do
	for i = Config.INTERMISSION, 1, -1 do
		status:SetAttribute("Seconds", i)
		status:SetAttribute("Phase", "intermission")
		status.Value = ("🏃 Race in %d s · Tornado level: %d · on a treadmill you skip the race"):format(i, levelValue.Value)
		task.wait(1)
	end
	runRound()
end

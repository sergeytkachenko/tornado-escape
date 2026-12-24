-- TornadoFX: малює воронку торнадо локально, навколо ядра, яке рухає сервер.
-- Воронка, що вигинається, хмара зверху, пил біля землі, уламки, блискавки, темне небо.
-- Унизу файла ще й усі звуки гри: музика, вітер, гул торнадо, звуки подій.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Hats = require(ReplicatedStorage:WaitForChild("Hats"))

local H = Config.TORNADO_HEIGHT
local R0 = Config.TORNADO_BASE_RADIUS
local R1 = Config.TORNADO_TOP_RADIUS
local SEGMENTS = 44
local SEG_H = H / SEGMENTS
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local BOTTOM_COLOR = Color3.fromRGB(112, 98, 84) -- пил біля землі
local TOP_COLOR = Color3.fromRGB(56, 58, 64) -- темна хмара вгорі

local fx = Instance.new("Folder")
fx.Name = "TornadoFX"

local function radiusAt(h)
	local f = math.clamp(h / H, 0, 1)
	return R0 + (R1 - R0) * f ^ 1.7
end

local function ghost(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
end

local function smoke(parent, color, sizeFrom, sizeTo, rate, lifeMin, lifeMax, speedMin, speedMax)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0
	e.LightInfluence = 1
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, sizeFrom),
		NumberSequenceKeypoint.new(1, sizeTo),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(lifeMin, lifeMax)
	e.Rate = rate
	e.Speed = NumberRange.new(speedMin, speedMax)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-140, 140)
	e.Parent = parent
	return e
end

-- Воронка: щільне ядро + напівпрозора оболонка з димом
local segments = {}
for i = 1, SEGMENTS do
	local h = (i - 0.5) * SEG_H
	local r = radiusAt(h)
	local color = BOTTOM_COLOR:Lerp(TOP_COLOR, math.min(1, h / H * 1.8))

	local inner = Instance.new("Part")
	inner.Name = "Funnel"
	inner.Shape = Enum.PartType.Cylinder
	inner.Size = Vector3.new(SEG_H * 1.3, r * 2, r * 2)
	inner.Material = Enum.Material.SmoothPlastic
	inner.Color = color
	inner.Transparency = 0.1
	ghost(inner)
	inner.Parent = fx

	local outer = Instance.new("Part")
	outer.Name = "FunnelHaze"
	outer.Shape = Enum.PartType.Cylinder
	outer.Size = Vector3.new(SEG_H * 1.3, r * 2.5, r * 2.5)
	outer.Material = Enum.Material.SmoothPlastic
	outer.Color = color:Lerp(Color3.new(1, 1, 1), 0.12)
	outer.Transparency = 0.75
	ghost(outer)
	outer.Parent = fx

	smoke(outer, color, r * 0.6, r * 1.05, 8, 1.2, 2.2, 4, 12)

	segments[i] = { inner = inner, outer = outer, h = h }
end

-- Пил і бруд біля землі
local dustBase = Instance.new("Part")
dustBase.Name = "Dust"
dustBase.Size = Vector3.new(R0 * 5, 4, R0 * 5)
dustBase.Transparency = 1
ghost(dustBase)
dustBase.Parent = fx
do
	local e = smoke(dustBase, Color3.fromRGB(128, 110, 90), 14, 34, 70, 1.5, 3, 10, 28)
	e.Acceleration = Vector3.new(0, 10, 0)
	local e2 = smoke(dustBase, Color3.fromRGB(90, 80, 70), 8, 18, 40, 1, 2, 20, 45)
	e2.Acceleration = Vector3.new(0, 25, 0)
end

-- Грозова хмара над воронкою: купа сплюснутих темних «клубів», а не рівний диск
local cloudRng = Random.new(11)
local cloudBlobs = {}
for i = 1, 22 do
	local dist = i <= 4 and cloudRng:NextNumber(0, 60) or cloudRng:NextNumber(90, 300)
	local angle = cloudRng:NextNumber(0, math.pi * 2)
	local sx = cloudRng:NextNumber(200, 340)
	local sz = cloudRng:NextNumber(200, 340)
	local sy = cloudRng:NextNumber(55, 95)
	local shade = cloudRng:NextInteger(44, 70)

	local p = Instance.new("Part")
	p.Name = "Cloud"
	p.Size = Vector3.new(sx, sy, sz)
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(shade, shade + 2, shade + 8)
	p.Transparency = 0.12
	ghost(p)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = fx
	if i % 3 == 0 then
		smoke(p, p.Color, 60, 100, 6, 3, 5, 2, 8)
	end

	cloudBlobs[i] = {
		part = p,
		dist = dist,
		angle = angle,
		y = cloudRng:NextNumber(18, 50),
	}
end

-- Уламки, які кружляють і піднімаються по спіралі
local DEBRIS_STYLES = {
	{ Enum.Material.WoodPlanks, Color3.fromRGB(125, 92, 60) },
	{ Enum.Material.Wood, Color3.fromRGB(96, 70, 46) },
	{ Enum.Material.Brick, Color3.fromRGB(150, 85, 70) },
	{ Enum.Material.Metal, Color3.fromRGB(120, 125, 130) },
	{ Enum.Material.Grass, Color3.fromRGB(64, 120, 56) },
}
local rng = Random.new()
local debris = {}
for i = 1, 30 do
	local style = DEBRIS_STYLES[rng:NextInteger(1, #DEBRIS_STYLES)]
	local p = Instance.new("Part")
	p.Name = "Debris"
	if i % 3 == 0 then
		p.Size = Vector3.new(rng:NextNumber(5, 9), 0.6, rng:NextNumber(1, 2)) -- дошки
	else
		p.Size = Vector3.new(rng:NextNumber(1.5, 4), rng:NextNumber(1.5, 4), rng:NextNumber(1.5, 4))
	end
	p.Material = style[1]
	p.Color = style[2]
	ghost(p)
	p.Parent = fx
	debris[i] = {
		part = p,
		h0 = rng:NextNumber(0, H * 0.75),
		rise = rng:NextNumber(8, 22),
		spread = rng:NextNumber(1.05, 1.7),
		phase = rng:NextNumber(0, math.pi * 2),
		tumble = rng:NextNumber(2, 5),
	}
end

-- Вигин воронки: верх відстає і погойдується
local function bend(h, t)
	local x = math.sin(t * 0.5 + h * 0.012) * h * 0.10 + math.sin(t * 1.3 + h * 0.05) * 3
	local z = -h * 0.16 + math.cos(t * 0.4 + h * 0.015) * h * 0.06
	return x, z
end

-- Капелюхи торнадо: з рівнем воно одягається смішніше. Дивиться на гравців, тобто вздовж траси вперед.
local HAT_PLACE = { -- на якій висоті «голова» торнадо і яка вона завбільшки
	face = { height = 75, scale = 36 },
	head = { height = 65, scale = 46 },
}
local hatFolder = Instance.new("Folder")
hatFolder.Name = "TornadoHats"
hatFolder.Parent = fx
local hatPieces = {}
local function dressTornado(level)
	hatFolder:ClearAllChildren()
	hatPieces = {}
	local best = {}
	for _, def in Config.HATS do
		if level >= def.level then
			best[def.slot] = def -- у Config вони йдуть від молодшого до старшого
		end
	end
	for slot, def in best do
		local place = HAT_PLACE[slot]
		for _, piece in Hats.build(def.id, place.scale, hatFolder) do
			piece.part.CastShadow = false
			table.insert(hatPieces, { part = piece.part, offset = piece.offset, height = place.height })
		end
	end
end

-- Під час бурі небо хмарніє, але лишається мультяшним, а не страшним
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "StormTint"
cc.Parent = Lighting
local STORM_TINT = Color3.fromRGB(216, 223, 238)
local STORM_CLOUDS = Color3.fromRGB(150, 156, 174)
local WHITE = Color3.new(1, 1, 1)
local baseDensity
local baseCover

local pos = Vector3.zero
local active = false
local t = 0
local storm = 0
local nextFlash = 4
local flashUntil = 0
local fog = 0

RunService.RenderStepped:Connect(function(dt)
	local model = workspace:FindFirstChild("Tornado")
	local core = model and model:FindFirstChild("Core")

	if core then
		local target = core.Position
		if not active or (target - pos).Magnitude > 150 then
			pos = target
			if not active then
				local level = ReplicatedStorage:FindFirstChild("Level")
				dressTornado(if level then level.Value else 1)
			end
			active = true
			fx.Parent = workspace
		else
			pos = pos:Lerp(target, 1 - math.exp(-20 * dt))
		end
		t += dt

		for i, seg in segments do
			local ox, oz = bend(seg.h, t)
			local cf = CFrame.new(pos.X + ox, seg.h, pos.Z + oz) * CFrame.Angles(0, t * 2 + i * 0.4, 0) * UPRIGHT
			seg.inner.CFrame = cf
			seg.outer.CFrame = cf
		end

		for _, piece in hatPieces do
			local ox, oz = bend(piece.height, t)
			piece.part.CFrame = CFrame.new(pos.X + ox, piece.height, pos.Z + oz)
				* CFrame.Angles(0, math.pi + math.sin(t * 0.7) * 0.25, math.sin(t * 1.1) * 0.06)
				* piece.offset
		end

		dustBase.CFrame = CFrame.new(pos.X, 3, pos.Z)

		local topX, topZ = bend(H, t)
		for _, c in cloudBlobs do
			local a = c.angle + t * 0.12
			c.part.CFrame = CFrame.new(
				pos.X + topX + math.cos(a) * c.dist,
				H + c.y,
				pos.Z + topZ + math.sin(a) * c.dist
			) * CFrame.Angles(0, a, 0)
		end

		for _, d in debris do
			local h = (d.h0 + t * d.rise) % (H * 0.75)
			local r = radiusAt(h) * d.spread + 4
			local a = d.phase + t * (70 / r + 0.6)
			local ox, oz = bend(h, t)
			d.part.CFrame = CFrame.new(pos.X + ox + math.cos(a) * r, h + 2, pos.Z + oz + math.sin(a) * r)
				* CFrame.Angles(t * d.tumble, a, t * d.tumble * 0.7)
		end

		if t > nextFlash then
			flashUntil = t + 0.09
			nextFlash = t + (math.random() < 0.4 and 0.25 or math.random(3, 8))
		end
	elseif active then
		active = false
		fx.Parent = nil
	end

	-- Плавно затемнюємо небо, коли торнадо на карті
	storm += ((active and 1 or 0) - storm) * math.min(1, dt * 1.5)
	local flash = (active and t < flashUntil) and 0.16 or 0 -- спалах слабкий: небо тепер світле, і різко блимати не треба
	cc.Brightness = -0.03 * storm + flash
	cc.Contrast = 0.04 * storm
	cc.TintColor = WHITE:Lerp(STORM_TINT, storm)

	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		baseCover = baseCover or clouds.Cover
		clouds.Cover = baseCover + (0.85 - baseCover) * storm
		clouds.Color = WHITE:Lerp(STORM_CLOUDS, storm)
	end

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		baseDensity = baseDensity or atmosphere.Density
		-- У забігу з туманом повітря стає густішим
		local wantFog = (active and ReplicatedStorage:GetAttribute("RoundEvent") == "fog") and 1 or 0
		fog += (wantFog - fog) * math.min(1, dt)
		atmosphere.Density = math.min(0.95, baseDensity + 0.1 * storm + 0.46 * fog)
	end
end)

----------------------------------------------------------------------
-- Звуки: музика, вітер, гул торнадо і звуки подій. Кнопка 🔊 унизу ліворуч вимикає весь звук.
----------------------------------------------------------------------
do
	local Players = game:GetService("Players")
	local SoundService = game:GetService("SoundService")

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local player = Players.LocalPlayer
	local IDS = Config.SOUNDS

	local group = Instance.new("SoundGroup")
	group.Name = "TornadoSounds"
	group.Parent = SoundService

	local function make(name, volume, looped)
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = "rbxassetid://" .. IDS[name]
		sound.Volume = volume
		sound.Looped = looped or false
		sound.SoundGroup = group
		sound.Parent = SoundService
		return sound
	end

	local MUSIC_VOLUME = 0.25

	local wind = make("windLoop", 0.22, true)
	local roar = make("roarLoop", 0, true)
	local musicLobby = make("musicLobby", 0, true)
	local musicRace = make("musicRace", 0, true)
	for _, sound in { wind, roar, musicLobby, musicRace } do
		sound:Play()
	end

	local oneShots = {
		thunder = make("thunder", 0.9),
		win = make("win", 0.8),
		gust = make("gust", 0.9),
		buy = make("buy", 0.7),
		chime = make("chime", 0.8),
		beep = make("beep", 0.5),
		caught = make("caught", 0.9),
	}

	remotes:WaitForChild("Sfx").OnClientEvent:Connect(function(name)
		local sound = oneShots[name]
		if sound then
			sound.TimePosition = 0
			sound:Play()
		end
	end)

	-- У лобі грає спокійна музика, у забігу швидка; гул торнадо гучнішає, коли воно близько
	RunService.Heartbeat:Connect(function(dt)
		local tornado = workspace:FindFirstChild("Tornado")
		local core = tornado and tornado:FindFirstChild("Core")
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local racing = core ~= nil and root ~= nil and root.Position.Z > Config.START_Z - 150
		local k = math.min(1, dt * 2)

		musicRace.Volume += ((racing and MUSIC_VOLUME or 0) - musicRace.Volume) * k
		musicLobby.Volume += ((racing and 0 or MUSIC_VOLUME * 0.8) - musicLobby.Volume) * k

		local roarTarget = 0
		if core and root then
			local gap = math.abs(root.Position.Z - core.Position.Z)
			roarTarget = math.clamp(1 - gap / 700, 0, 1) ^ 2 * 1.2
		end
		roar.Volume += (roarTarget - roar.Volume) * k
		roar.PlaybackSpeed = 0.8 + math.min(1, roarTarget) * 0.3
	end)

	-- Кнопка вимкнення звуку
	local gui = Instance.new("ScreenGui")
	gui.Name = "SoundGui"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local button = Instance.new("TextButton")
	button.Name = "Mute"
	button.AnchorPoint = Vector2.new(0, 1)
	button.Position = UDim2.new(0, 12, 1, -12)
	button.Size = UDim2.fromOffset(44, 44)
	button.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	button.BackgroundTransparency = 0.35
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 22
	button.Text = "🔊"
	-- На телефоні внизу ліворуч джойстик, тому там кнопка стоїть угорі праворуч
	local function placeMute()
		local height = gui.AbsoluteSize.Y
		local phone = height > 0 and height < Config.PHONE_HEIGHT
		button.AnchorPoint = if phone then Vector2.new(1, 0) else Vector2.new(0, 1)
		button.Position = if phone then UDim2.new(1, -12, 0, 6) else UDim2.new(0, 12, 1, -12)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeMute)
	placeMute()
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button
	button.Parent = gui

	local muted = false
	button.Activated:Connect(function()
		muted = not muted
		group.Volume = muted and 0 or 1
		button.Text = muted and "🔇" or "🔊"
	end)
end

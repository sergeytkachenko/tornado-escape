-- Smash: кумедна фізика на трасі. Гравець вдарився об перешкоду — вона відлітає, а він перекидається.
-- З каменем Сили перешкоду б'є вогняний кулак, і вона летить за обрій, а гравець біжить далі.
-- Удар помічає й одразу малює клієнт самого гравця, щоб не було затримки. Сервер перевіряє його,
-- рахує заряди (атрибут GemLeft) і щит (атрибут Shield) та показує удар іншим гравцям.
-- Легкі речі (атрибут Light) просто розсипаються на шматки: з ніг не збивають і заряд не забирають.
-- Уламки рухає формула, а не фізика Roblox: вони нікого не штовхають і не гальмують телефон.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local smashEvent = remotes:WaitForChild("Smash")
local status = ReplicatedStorage:WaitForChild("Status")
local player = Players.LocalPlayer

local RED = Color3.fromRGB(255, 59, 48)
local ORANGE = Color3.fromRGB(255, 157, 46)
local YELLOW = Color3.fromRGB(255, 240, 168)
local WHITE = Color3.new(1, 1, 1)
local WOOD = { Color3.fromRGB(207, 149, 83), Color3.fromRGB(169, 109, 51), Color3.fromRGB(217, 162, 98) }
local ROAD = { Color3.fromRGB(107, 110, 122), Color3.fromRGB(140, 143, 156), Color3.fromRGB(87, 90, 102) }

local VISIBLE = 420 -- далі за стільки студів від камери ефектів не малюємо
local MAX_BITS = 110 -- стільки уламків водночас: більше телефону важко
local BODY = 1.7 -- приблизно пів ширини гравця

local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name = "SmashFX"
folder.Parent = workspace

local function newPart(size, color, material, shape)
	local p = Instance.new("Part")
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

----------------------------------------------------------------------
-- Іскри, вогонь, пил і зірочки: по одному джерелу на все, його лише переносимо до місця удару
----------------------------------------------------------------------
local anchor = newPart(Vector3.new(1, 1, 1), WHITE)
anchor.Name = "Anchor"
anchor.Transparency = 1
anchor.CFrame = CFrame.new(0, -50, 0)
anchor.Parent = folder
local spot = Instance.new("Attachment")
spot.Parent = anchor

local function emitter(texture, color, size0, size1, life, speed, drag, light)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/" .. texture
	e.Color = color
	e.Size = NumberSequence.new(size0, size1)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(life * 0.5, life)
	e.Speed = NumberRange.new(speed * 0.3, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.Drag = drag
	e.LightEmission = light
	e.LightInfluence = 0
	e.Rate = 0
	e.Enabled = false
	return e
end

local FLAME = ColorSequence.new({
	ColorSequenceKeypoint.new(0, YELLOW),
	ColorSequenceKeypoint.new(0.35, ORANGE),
	ColorSequenceKeypoint.new(1, RED),
})
local sparks = emitter("sparkles_main.dds", FLAME, 2.6, 0.2, 0.8, 60, 3, 1)
local flames = emitter("fire_main.dds", FLAME, 5, 1, 0.6, 38, 3, 0.9)
local dust = emitter("smoke_main.dds", ColorSequence.new(Color3.fromRGB(245, 240, 230)), 2.5, 7, 0.7, 26, 4, 0.2)
local shine = emitter("sparkles_main.dds", ColorSequence.new(Color3.fromRGB(255, 225, 90)), 2.4, 0.4, 0.7, 30, 3, 0.8)
for _, e in { sparks, flames, dust, shine } do
	e.Parent = spot
end

----------------------------------------------------------------------
-- Уламки: летять, підстрибують на дорозі, котяться й тануть
----------------------------------------------------------------------
local bits = {}

local function throw(pieces, pos, velocity, spin, half, life, gravity, onEnd)
	if #bits >= MAX_BITS then
		local old = table.remove(bits, 1)
		for _, piece in old.pieces do
			piece.part:Destroy()
		end
	end
	for _, piece in pieces do
		piece.clear = piece.part.Transparency
		piece.part.CFrame = CFrame.new(pos) * piece.offset
		piece.part.Parent = folder
	end
	table.insert(bits, {
		pieces = pieces,
		pos = pos,
		velocity = velocity,
		spin = spin,
		turn = CFrame.new(),
		half = half,
		left = life,
		gravity = gravity,
		onEnd = onEnd,
	})
end

local function randomSpin(power)
	return Vector3.new(rng:NextNumber(-power, power), rng:NextNumber(-power, power), rng:NextNumber(-power, power))
end

local function chips(count, pos, colors, size, power, drift, material)
	for _ = 1, count do
		local a = rng:NextNumber(0, math.pi * 2)
		local out = power * rng:NextNumber(0.4, 1)
		local chip = newPart(size * rng:NextNumber(0.6, 1.3), colors[rng:NextInteger(1, #colors)], material)
		throw(
			{ { part = chip, offset = CFrame.new() } },
			pos,
			Vector3.new(math.cos(a) * out, rng:NextNumber(0.7, 1.3) * power, math.sin(a) * out) + drift,
			randomSpin(14),
			0.4,
			rng:NextNumber(1, 1.6),
			90
		)
	end
end

-- Хвиля від удару: смужки розбігаються колом по дорозі
local function ring(pos, color, speed, drift)
	for i = 1, 14 do
		local turn = CFrame.Angles(0, i / 14 * math.pi * 2, 0)
		local bar = newPart(Vector3.new(4.5, 0.25, 1.1), color, Enum.Material.Neon)
		throw({ { part = bar, offset = turn } }, Vector3.new(pos.X, 0.4, pos.Z), turn.LookVector * speed + drift, Vector3.zero, 0.2, 0.4, 0)
	end
end

local function updateBits(dt)
	for i = #bits, 1, -1 do
		local bit = bits[i]
		bit.left -= dt
		bit.velocity -= Vector3.new(0, bit.gravity * dt, 0)
		bit.pos += bit.velocity * dt
		if bit.pos.Y < bit.half and bit.velocity.Y < 0 then
			local v = bit.velocity
			local up = if v.Y < -9 then -v.Y * 0.5 else 0
			bit.pos = Vector3.new(bit.pos.X, bit.half, bit.pos.Z)
			bit.velocity = Vector3.new(v.X * 0.75, up, v.Z * 0.75)
			bit.spin *= 0.7
		end
		bit.turn = CFrame.Angles(bit.spin.X * dt, bit.spin.Y * dt, bit.spin.Z * dt) * bit.turn
		local fade = math.clamp(bit.left / 0.35, 0, 1)
		local cf = CFrame.new(bit.pos) * bit.turn
		for _, piece in bit.pieces do
			piece.part.CFrame = cf * piece.offset
			piece.part.Transparency = 1 - (1 - piece.clear) * fade
		end
		if bit.left <= 0 then
			table.remove(bits, i)
			for _, piece in bit.pieces do
				piece.part:Destroy()
			end
			if bit.onEnd then
				bit.onEnd(bit.pos)
			end
		end
	end
end

----------------------------------------------------------------------
-- Те, що кілька митей тримається біля гравця: слово, зірочки над головою, вогняний кулак
----------------------------------------------------------------------
local followers = {} -- { age, life, update(age), stop() }

local function follow(life, update, stop)
	table.insert(followers, { age = 0, life = life, update = update, stop = stop })
end

local function updateFollowers(dt)
	for i = #followers, 1, -1 do
		local f = followers[i]
		f.age += dt
		if f.age >= f.life then
			table.remove(followers, i)
			f.stop()
		else
			f.update(f.age)
		end
	end
end

local function sign(text, color, width, height)
	local holder = newPart(Vector3.new(0.2, 0.2, 0.2), WHITE)
	holder.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(width, height)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.MaxDistance = 2000
	gui.Parent = holder
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = color
	label.Rotation = -6
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(23, 40, 74)
	stroke.Thickness = 4
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = label
	return holder, scale
end

local function word(root, dir, text, color)
	local holder, scale = sign(text, color, 15, 4.5)
	local function place()
		holder.CFrame = CFrame.new(root.Position + dir * 12 + Vector3.new(0, 9, 0))
	end
	place()
	holder.Parent = folder
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	follow(0.85, place, function()
		holder:Destroy()
	end)
end

local function dizzyStars(root)
	local stars = {}
	for i = 1, 3 do
		local holder, scale = sign("⭐", WHITE, 1.6, 1.6)
		scale.Scale = 1
		holder.Parent = folder
		stars[i] = holder
	end
	follow(Config.TUMBLE_TIME + 0.7, function(age)
		for i, holder in stars do
			local a = age * 8 + i * math.pi * 2 / 3
			holder.CFrame = CFrame.new(root.Position + Vector3.new(math.cos(a) * 2.2, 3.6, math.sin(a) * 2.2))
		end
	end, function()
		for _, holder in stars do
			holder:Destroy()
		end
	end)
end

-- Кулак складений з деталей. Летить поперед гравця, тому його видно на будь-якій швидкості.
local function fist(root, dir)
	local BALL, NEON = Enum.PartType.Ball, Enum.Material.Neon
	local pieces = {}
	local function add(size, color, offset, material, shape)
		local p = newPart(size, color, material, shape)
		p.Transparency = 0.05
		p.Parent = folder
		table.insert(pieces, { part = p, offset = offset })
		return p
	end
	add(Vector3.new(6, 5, 4.6), RED, CFrame.new())
	add(Vector3.new(4.4, 3.8, 5), ORANGE, CFrame.new(0, -0.2, 4.4))
	add(Vector3.new(5, 4.4, 1), YELLOW, CFrame.new(0, -0.2, 3), NEON)
	for i = 0, 3 do
		local x = -2.25 + i * 1.5
		add(Vector3.new(1.4, 2.8, 1.8), ORANGE, CFrame.new(x, 0.5, -2.6))
		add(Vector3.new(1.9, 1.9, 1.9), RED, CFrame.new(x, 1.9, -2.3), nil, BALL)
		add(Vector3.new(1.4, 1.3, 1.6), RED, CFrame.new(x, -1.5, -2.4))
	end
	add(Vector3.new(1.5, 1.6, 4), ORANGE, CFrame.new(-3.4, -0.9, -1) * CFrame.Angles(0, -0.25, 0))
	local fire = flames:Clone()
	fire.Size = NumberSequence.new(4.5, 1)
	fire.Speed = NumberRange.new(2, 10)
	fire.Lifetime = NumberRange.new(0.2, 0.4)
	fire.Rate = 130
	fire.Enabled = true
	fire.Parent = pieces[1].part

	local LIFE = 0.42
	local function place(age)
		local k = math.min(1, age / 0.09)
		local ahead = -6 + 13 * k + 14 * math.max(0, age - 0.09)
		local at = root.Position + dir * ahead + Vector3.new(0, 1.8, 0)
		local cf = CFrame.lookAt(at, at + dir)
		local fade = math.clamp((LIFE - age) / 0.16, 0, 1)
		for _, piece in pieces do
			piece.part.CFrame = cf * piece.offset
			piece.part.Transparency = 1 - 0.95 * fade
		end
	end
	place(0)
	follow(LIFE, place, function()
		for _, piece in pieces do
			piece.part:Destroy()
		end
	end)
end

-- Розжарені тріщини й вибиті плити навколо місця удару
local function crater(pos)
	local rise = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local sink = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.5)
	for i = 1, 9 do
		local turn = CFrame.new(pos.X, 0, pos.Z) * CFrame.Angles(0, i / 9 * math.pi * 2 + rng:NextNumber(-0.15, 0.15), 0)
		local length = rng:NextNumber(9, 16)
		local crack = newPart(Vector3.new(0.7, 0.12, length), ORANGE, Enum.Material.Neon)
		crack.CFrame = turn * CFrame.new(0, 0.08, -length / 2)
		crack.Parent = folder
		TweenService:Create(crack, sink, { Transparency = 1 }):Play()
		Debris:AddItem(crack, 2.2)

		local slab = newPart(Vector3.new(4, 1, 5), ROAD[i % #ROAD + 1], Enum.Material.Concrete)
		local up = turn * CFrame.Angles(0, 0.35, 0) * CFrame.new(0, 0.9, -8) * CFrame.Angles(-0.75, 0, 0)
		slab.CFrame = up - Vector3.new(0, 4, 0)
		slab.Parent = folder
		TweenService:Create(slab, rise, { CFrame = up }):Play()
		task.delay(0.2, function()
			if slab.Parent then
				TweenService:Create(slab, sink, { CFrame = up - Vector3.new(0, 5, 0) }):Play()
			end
		end)
		Debris:AddItem(slab, 2.4)
	end
end

----------------------------------------------------------------------
-- Звук і тряска
----------------------------------------------------------------------
local thud = Instance.new("Sound")
thud.Name = "smash"
thud.SoundId = "rbxassetid://" .. Config.SOUNDS.rock
thud.Volume = 0.8
thud.Parent = SoundService
task.spawn(function()
	thud.SoundGroup = SoundService:WaitForChild("TornadoSounds", 30) -- щоб кнопка 🔊 вимикала й цей звук
end)

local shake = 0

----------------------------------------------------------------------
-- Увесь удар разом
----------------------------------------------------------------------
local function playHit(main, hitter, strong)
	local char = hitter.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not main.Parent then
		return
	end
	-- Летить копія, а справжню перешкоду ховаємо
	local pos = main.Position
	local pieces = {}
	local originals = main:GetChildren()
	table.insert(originals, main)
	for _, piece in originals do
		if piece.Name == "Hull" then
			piece.CanCollide = false -- невидима коробка: летять лише шматки в ній
		elseif piece:IsA("BasePart") then
			local copy = newPart(piece.Size, piece.Color, piece.Material)
			copy.Transparency = if piece.Transparency < 1 then piece.Transparency else 0
			table.insert(pieces, { part = copy, offset = CFrame.new(-pos) * piece.CFrame })
			piece.CanCollide = false
			piece.Transparency = 1
		end
	end

	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - pos).Magnitude > VISIBLE then
		for _, piece in pieces do
			piece.part:Destroy()
		end
		return
	end

	local flat = Vector3.new(pos.X - root.Position.X, 0, pos.Z - root.Position.Z)
	local moving = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
	local dir = if moving.Magnitude > 4 then moving.Unit elseif flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis
	local hum = char:FindFirstChildOfClass("Humanoid")
	local speed = math.max(moving.Magnitude, if hum then hum.WalkSpeed else 16)
	local drift = dir * speed * 0.5
	local mine = hitter == player

	anchor.CFrame = CFrame.new(pos)
	if main:GetAttribute("Light") then
		-- Легкі речі розлітаються на шматки, кожен у свій бік
		for _, piece in pieces do
			local at = pos + piece.offset.Position
			piece.offset = piece.offset.Rotation
			throw(
				{ piece },
				at,
				dir * (speed * 0.8 + rng:NextNumber(12, 48)) + Vector3.new(rng:NextNumber(-26, 26), rng:NextNumber(24, 62), rng:NextNumber(-8, 8)),
				randomSpin(13),
				math.min(piece.part.Size.Y, piece.part.Size.Z) / 2,
				rng:NextNumber(1.5, 2.2),
				100
			)
		end
		ring(pos, WHITE, 24, drift)
		dust:Emit(8)
		shine:Emit(10)
		if mine then
			thud.PlaybackSpeed = rng:NextNumber(1.5, 1.9)
			thud.TimePosition = 0
			thud:Play()
			shake = math.max(shake, 0.2)
		end
		return
	end
	if mine then
		thud.PlaybackSpeed = if strong then 0.8 else 1.25
		thud.TimePosition = 0
		thud:Play()
		shake = if strong then 1 else 0.45
	end

	if strong then
		local side = dir:Cross(Vector3.yAxis)
		throw(
			pieces,
			pos,
			dir * (speed + 170) + Vector3.new(0, 62, 0) + side * rng:NextNumber(-14, 14),
			randomSpin(16),
			main.Size.Y / 2,
			1.7,
			16,
			function(at)
				-- Блимнула зірочкою за обрієм
				local star, scale = sign("⭐", WHITE, 34, 34)
				star.CFrame = CFrame.new(at)
				star.Parent = folder
				TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, true), { Scale = 1 }):Play()
				Debris:AddItem(star, 0.5)
			end
		)
		local tail = flames:Clone()
		tail.Size = NumberSequence.new(6, 1.5)
		tail.Speed = NumberRange.new(2, 8)
		tail.Rate = 110
		tail.Enabled = true
		tail.Parent = pieces[#pieces].part
		fist(root, dir)
		crater(pos)
		ring(pos, ORANGE, 55, Vector3.zero)
		chips(10, pos, WOOD, Vector3.new(0.6, 0.4, 3), 34, drift, Enum.Material.Wood)
		chips(10, Vector3.new(pos.X, 1, pos.Z), ROAD, Vector3.new(1.3, 1.1, 1.2), 28, Vector3.zero, Enum.Material.Slate)
		sparks:Emit(60)
		flames:Emit(30)
		dust:Emit(12)
		word(root, dir, "BOOM!", RED)
	else
		throw(
			pieces,
			pos,
			dir * (speed * 0.8 + 34) + Vector3.new(rng:NextNumber(-14, 14), rng:NextNumber(42, 56), 0),
			Vector3.new(dir.Z, rng:NextNumber(-0.4, 0.4), -dir.X) * 9,
			main.Size.Y / 2,
			2.4,
			100
		)
		ring(pos, WHITE, 32, Vector3.zero)
		chips(7, pos, WOOD, Vector3.new(0.5, 0.35, 2.4), 24, drift, Enum.Material.Wood)
		dust:Emit(16)
		shine:Emit(14)
		word(root, dir, "BONK!", Color3.fromRGB(255, 190, 40))
	end
end

----------------------------------------------------------------------
-- Кумедний перекид самого гравця
----------------------------------------------------------------------
local tumble = 0 -- номер перекиду: якщо він змінився, старий уже не має ставити гравця на ноги
local safeUntil = 0

local function startTumble(hum, root, dir, speed)
	tumble += 1
	local mine = tumble
	safeUntil = os.clock() + Config.TUMBLE_TIME + Config.TUMBLE_SAFE
	hum.PlatformStand = true
	root.AssemblyLinearVelocity = dir * math.clamp(speed * 0.25, 10, 45) + Vector3.new(0, 48, 0)
	-- Сальто вперед: один повний оберт за час перекиду
	root.AssemblyAngularVelocity = Vector3.yAxis:Cross(dir) * (math.pi * 2 / Config.TUMBLE_TIME)
	dizzyStars(root)
	task.delay(Config.TUMBLE_TIME, function()
		if tumble ~= mine or not root.Parent or hum.Health <= 0 then
			return
		end
		local at = root.Position
		at = Vector3.new(at.X, math.max(at.Y, 3.6), at.Z)
		root.CFrame = CFrame.lookAt(at, at + dir)
		root.AssemblyAngularVelocity = Vector3.zero
		root.AssemblyLinearVelocity = dir * math.min(speed, hum.WalkSpeed) * 0.6
		hum.PlatformStand = false
		hum:ChangeState(Enum.HumanoidStateType.Freefall) -- приземлиться й побіжить далі
	end)
end

-- Торнадо підхопило: далі гравцем керує воно, на ноги його не ставимо
remotes:WaitForChild("Flung").OnClientEvent:Connect(function()
	tumble += 1
end)

----------------------------------------------------------------------
-- Чи вдариться гравець об перешкоду за наступну мить
----------------------------------------------------------------------
local obstacles = {}
local function track(item)
	if item:IsA("BasePart") then
		obstacles[item] = true
	end
end
CollectionService:GetInstanceAddedSignal("Obstacle"):Connect(track)
CollectionService:GetInstanceRemovedSignal("Obstacle"):Connect(function(item)
	obstacles[item] = nil
end)
for _, item in CollectionService:GetTagged("Obstacle") do
	track(item)
end

-- Чи перетинає відрізок шляху перешкоду, збільшену на пів ширини гравця (якщо дивитись згори)
local function crosses(item, from, to)
	local a = item.CFrame:PointToObjectSpace(from)
	local b = item.CFrame:PointToObjectSpace(to)
	local enter, leave = 0, 1
	for _, axis in { { a.X, b.X, item.Size.X }, { a.Z, b.Z, item.Size.Z } } do
		local start, move, half = axis[1], axis[2] - axis[1], axis[3] / 2 + BODY
		if math.abs(move) < 0.0001 then
			if math.abs(start) > half then
				return false
			end
		else
			local t1, t2 = (-half - start) / move, (half - start) / move
			enter = math.max(enter, math.min(t1, t2))
			leave = math.min(leave, math.max(t1, t2))
		end
	end
	return enter <= leave
end

RunService.PreSimulation:Connect(function(dt)
	if status:GetAttribute("Phase") ~= "race" then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 or root.Position.Z < Config.START_Z or player:GetAttribute("AdminFly") then
		return
	end
	local v = root.AssemblyLinearVelocity
	local going = Vector3.new(v.X, 0, v.Z)
	local wish = hum.MoveDirection * hum.WalkSpeed -- коли вже вперся в перешкоду, справжня швидкість нульова
	if not hum.PlatformStand and wish.Magnitude > going.Magnitude then
		going = wish
	end
	local speed = going.Magnitude
	if speed < 5 then
		return
	end
	local from = root.Position
	local to = from + going * (dt * 2 + 0.03)
	for item in obstacles do
		local gap = item.Position - from
		if
			item.CanCollide
			and item.Anchored
			and math.abs(gap.Z) < 40
			and from.Y - 2.4 < item.Position.Y + item.Size.Y / 2 -- перестрибнув — не вдарився
			and gap.X * going.X + gap.Z * going.Z > 0
			and crosses(item, from, to)
		then
			local light = item:GetAttribute("Light") == true -- легке не збиває з ніг і не забирає заряд
			local strong = not light and (player:GetAttribute("GemLeft") or 0) > 0
			local shield = player:GetAttribute("Shield") == true
			local dir = going.Unit
			smashEvent:FireServer(item)
			playHit(item, player, strong)
			if not light and not strong and not shield and not hum.PlatformStand and os.clock() > safeUntil then
				startTumble(hum, root, dir, speed)
			end
			return
		end
	end
end)

-- Чужі удари показує сервер, свій уже намальовано
smashEvent.OnClientEvent:Connect(function(main, hitter, strong)
	if hitter ~= player and typeof(main) == "Instance" and hitter then
		playHit(main, hitter, strong)
	end
end)

----------------------------------------------------------------------
-- Камінці Сили кружляють біля гравця: скільки їх, стільки сильних ударів лишилось
----------------------------------------------------------------------
local gems = {} -- [player] = { деталі }

local function updateGems(now)
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local wanted = if root then p:GetAttribute("GemLeft") or 0 else 0
		local list = gems[p] or {}
		gems[p] = list
		while #list > wanted do
			local spent = table.remove(list)
			if spent then
				spent:Destroy()
			end
		end
		while #list < wanted do
			local stone = newPart(Vector3.new(1, 1, 1), RED, Enum.Material.Neon)
			stone.Name = "StrengthGem"
			stone.Parent = folder
			table.insert(list, stone)
		end
		for i, stone in list do
			local a = now * 3 + i * math.pi * 2 / #list
			local at = root.Position + Vector3.new(math.cos(a) * 3.4, 2.6 + math.sin(now * 4 + i) * 0.4, math.sin(a) * 3.4)
			stone.CFrame = CFrame.new(at) * CFrame.Angles(0, now * 4, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35))
		end
	end
end

-- Камінь, що стоїть на трасі, крутиться, щоб його помітили
local function spinPickups(now)
	for _, item in CollectionService:GetTagged("GemPickup") do
		if item:IsA("BasePart") and item.Parent then
			local up = Vector3.new(0, math.sin(now * 2.5) * 0.7, 0)
			local base = Vector3.new(item.Position.X, 5, item.Position.Z)
			item.CFrame = CFrame.new(base + up) * CFrame.Angles(0, now * 2.2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35))
		end
	end
end

Players.PlayerRemoving:Connect(function(p)
	for _, stone in gems[p] or {} do
		stone:Destroy()
	end
	gems[p] = nil
end)

RunService:BindToRenderStep("SmashFX", Enum.RenderPriority.Camera.Value + 3, function(dt)
	updateBits(dt)
	updateFollowers(dt)
	updateGems(os.clock())
	spinPickups(os.clock())
	if shake > 0.02 then
		shake *= math.exp(-dt * 7)
		local camera = workspace.CurrentCamera
		local m = shake * 1.1
		camera.CFrame *= CFrame.new((math.random() - 0.5) * m, (math.random() - 0.5) * m, 0)
	end
end)

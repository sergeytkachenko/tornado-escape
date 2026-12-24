-- Hats: форма капелюхів. Одна й та сама для торнадо (його малює TornadoFX) і для гравця (одягає GameManager).
-- Міра: голова радіусом 1 із центром у нулі, обличчя дивиться в бік -Z. Справжній розмір задає scale.
local Hats = {}

local BLACK = Color3.fromRGB(28, 28, 36)
local GOLD = Color3.fromRGB(255, 205, 60)
local ORANGE = Color3.fromRGB(255, 130, 40)
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- циліндр стоїть
local FORWARD = CFrame.Angles(0, math.pi / 2, 0) -- циліндр дивиться вперед, як лінза

local SHAPES = {
	glasses = function(add)
		for _, side in { -1, 1 } do
			add(Vector3.new(0.12, 0.98, 0.98), CFrame.new(side * 0.52, 0.1, -1) * FORWARD, ORANGE, CYLINDER)
			add(Vector3.new(0.16, 0.78, 0.78), CFrame.new(side * 0.52, 0.1, -1.05) * FORWARD, BLACK, CYLINDER)
			add(Vector3.new(0.1, 0.12, 1.1), CFrame.new(side * 1.02, 0.16, -0.48), ORANGE)
		end
		add(Vector3.new(0.3, 0.14, 0.12), CFrame.new(0, 0.2, -1), ORANGE)
	end,
	pirate = function(add)
		add(Vector3.new(0.14, 2.9, 2.9), CFrame.new(0, 0.78, 0) * UPRIGHT, BLACK, CYLINDER)
		add(Vector3.new(0.8, 1.9, 1.9), CFrame.new(0, 1.2, 0) * UPRIGHT, BLACK, CYLINDER)
		add(Vector3.new(2.9, 0.9, 0.18), CFrame.new(0, 1.25, -1.15), BLACK)
		add(Vector3.new(1.7, 0.45, 0.18), CFrame.new(0, 1.9, -1.15), BLACK)
		add(Vector3.new(2.9, 0.12, 0.22), CFrame.new(0, 0.86, -1.17), GOLD)
		add(Vector3.new(0.6, 0.6, 0.12), CFrame.new(0, 1.45, -1.28) * CFrame.Angles(0, 0, math.pi / 4), GOLD)
	end,
	crown = function(add)
		add(Vector3.new(0.6, 2.3, 2.3), CFrame.new(0, 1, 0) * UPRIGHT, GOLD, CYLINDER)
		for i = 0, 7 do
			local turn = CFrame.Angles(0, i * math.pi / 4, 0)
			local gem = if i % 2 == 0 then Color3.fromRGB(230, 60, 80) else Color3.fromRGB(70, 150, 255)
			add(Vector3.new(0.5, 0.7, 0.14), turn * CFrame.new(0, 1.55, -1.08), GOLD)
			add(Vector3.new(0.3, 0.3, 0.3), turn * CFrame.new(0, 1.98, -1.08), gem, BALL)
		end
	end,
}

-- Створює деталі капелюха в parent. Повертає список { part, offset }: offset — місце деталі відносно центра голови.
function Hats.build(id, scale, parent)
	local pieces = {}
	SHAPES[id](function(size, offset, color, shape)
		local p = Instance.new("Part")
		p.Name = "HatPart"
		p.Shape = shape or Enum.PartType.Block
		p.Size = size * scale
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Anchored = true
		p.Parent = parent
		table.insert(pieces, { part = p, offset = CFrame.new(offset.Position * scale) * offset.Rotation })
	end)
	return pieces
end

return Hats

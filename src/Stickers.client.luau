-- Stickers: альбом наліпок. Кнопка відкриває сітку картинок; отримані яскраві, решта бліді.
-- Хто яку наліпку має, вирішує сервер (атрибут Stickers), тут лише малюнок.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local player = Players.LocalPlayer

local DARK = Color3.fromRGB(20, 20, 30)
local EMPTY = Color3.fromRGB(52, 54, 72)
local PURPLE = Color3.fromRGB(150, 90, 220)
local GOLD = Color3.fromRGB(255, 215, 60)
local WHITE = Color3.new(1, 1, 1)
-- Кожен рядок має свій колір, щоб було видно, що збираєш саме рядок
local ROW_COLORS = {
	Color3.fromRGB(70, 170, 110),
	Color3.fromRGB(60, 140, 230),
	Color3.fromRGB(110, 110, 200),
	Color3.fromRGB(230, 140, 60),
	Color3.fromRGB(215, 80, 120),
}

local PER_ROW = Config.STICKERS_PER_ROW
local ROWS = math.ceil(#Config.STICKERS / PER_ROW)

local function make(class: string, parent, props, radius: number?): any
	local item: any = Instance.new(class :: any)
	for key, value in props do
		item[key] = value
	end
	if radius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = item
	end
	item.Parent = parent
	return item
end

local function makeText(class: string, parent, props, maxSize: number, radius: number?): any
	local item = make(class, parent, {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = WHITE,
		TextScaled = true,
	}, radius)
	for key, value in props do
		item[key] = value
	end
	make("UITextSizeConstraint", item, { MaxTextSize = maxSize })
	return item
end

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "StickersGui", ResetOnSpawn = false, DisplayOrder = 5 })

local openButton = make("TextButton", gui, {
	Name = "OpenStickers",
	BackgroundColor3 = PURPLE,
	TextColor3 = WHITE,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
}, 10)

local panel = make("Frame", gui, {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.08,
	Visible = false,
}, 14)

local title = makeText("TextLabel", panel, {
	Name = "Title",
	Position = UDim2.fromOffset(16, 8),
	Size = UDim2.new(0.55, -16, 0, 30),
	TextXAlignment = Enum.TextXAlignment.Left,
}, 22)
makeText("TextLabel", panel, {
	Name = "Reward",
	Position = UDim2.new(0.55, 0, 0, 12),
	Size = UDim2.new(0.45, -56, 0, 22),
	TextColor3 = GOLD,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = ("Fill a row: +%d 🏆"):format(Config.STICKER_ROW_REWARD),
}, 16)
local closeButton = make("TextButton", panel, {
	Name = "Close",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 2),
	Size = UDim2.fromOffset(44, 44),
	BackgroundColor3 = Color3.fromRGB(200, 60, 60),
	TextColor3 = WHITE,
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	Text = "X",
}, 8)

local HINT = "Tap a sticker to see how to get it"
local hint = makeText("TextLabel", panel, {
	Name = "Hint",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -6),
	Size = UDim2.new(1, -28, 0, 26),
	Text = HINT,
}, 18)

-- Сітка: рядок наліпок, а праворуч нагорода за нього. Розміри в частках, тож на телефоні вона просто нижча.
local grid = make("Frame", panel, {
	Name = "Grid",
	Position = UDim2.fromOffset(12, 50),
	Size = UDim2.new(1, -24, 1, -88),
	BackgroundTransparency = 1,
})
local COLUMN = 1 / (PER_ROW + 1)

local cells, rewards = {}, {}
for i, def in Config.STICKERS do
	local row, column = (i - 1) // PER_ROW, (i - 1) % PER_ROW
	local cell = makeText("TextButton", grid, {
		Name = def.id,
		Position = UDim2.new(column * COLUMN, 3, row / ROWS, 3),
		Size = UDim2.new(COLUMN, -6, 1 / ROWS, -6),
		BackgroundTransparency = 0,
		Text = def.icon,
	}, 44, 10)
	make("UIPadding", cell, { PaddingTop = UDim.new(0.1, 0), PaddingBottom = UDim.new(0.1, 0) })
	cell.Activated:Connect(function()
		hint.Text = def.text
	end)
	cells[i] = cell
end
for row = 0, ROWS - 1 do
	rewards[row] = makeText("TextLabel", grid, {
		Name = "RowReward",
		Position = UDim2.new(PER_ROW * COLUMN, 3, row / ROWS, 3),
		Size = UDim2.new(COLUMN, -6, 1 / ROWS, -6),
		TextColor3 = GOLD,
	}, 22)
end

local compact = false
local function refresh()
	local have = {}
	for _, id in string.split(player:GetAttribute("Stickers") or "", ",") do
		have[id] = true
	end
	local count, inRow = 0, {}
	for i, def in Config.STICKERS do
		local row = (i - 1) // PER_ROW
		local got = have[def.id] == true
		if got then
			count += 1
			inRow[row] = (inRow[row] or 0) + 1
		end
		cells[i].BackgroundColor3 = if got then ROW_COLORS[row % #ROW_COLORS + 1] else EMPTY
		cells[i].TextTransparency = if got then 0 else 0.75
	end
	for row, label in rewards do
		label.Text = if inRow[row] == PER_ROW then "✅" else ("+%d 🏆"):format(Config.STICKER_ROW_REWARD)
	end
	title.Text = ("📒 Stickers %d/%d"):format(count, #Config.STICKERS)
	openButton.Text = if compact then ("📒 %d"):format(count) else ("📒 Stickers %d/%d"):format(count, #Config.STICKERS)
end

local function layout()
	local height = gui.AbsoluteSize.Y
	compact = height > 0 and height < Config.PHONE_HEIGHT
	panel.Size = UDim2.fromOffset(440, if height > 0 then math.min(440, height - 12) else 440)
	openButton.AnchorPoint = Vector2.new(0, if compact then 0 else 0.5)
	openButton.Position = if compact then UDim2.fromOffset(142, 6) else UDim2.new(0, 12, 0.5, 92)
	openButton.Size = if compact then UDim2.fromOffset(62, 40) else UDim2.fromOffset(150, 40)
	refresh()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
player:GetAttributeChangedSignal("Stickers"):Connect(refresh)
layout()

local function shopPanel()
	local shopGui = gui.Parent and gui.Parent:FindFirstChild("ShopGui")
	return shopGui and shopGui:FindFirstChild("Panel")
end
local function setOpen(open)
	panel.Visible = open
	hint.Text = HINT
	local shop = shopPanel()
	if open and shop then
		shop.Visible = false -- два вікна одне на одному не тримаємо
	end
end
openButton.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)
task.spawn(function()
	local shop = gui.Parent:WaitForChild("ShopGui"):WaitForChild("Panel")
	shop:GetPropertyChangedSignal("Visible"):Connect(function()
		if shop.Visible then
			panel.Visible = false
		end
	end)
end)

-- Під час забігу на телефоні альбом не закриває дорогу (атрибут ставить HUD)
player:GetAttributeChangedSignal("PhoneRace"):Connect(function()
	local racing = player:GetAttribute("PhoneRace") == true
	openButton.Visible = not racing
	if racing then
		setOpen(false)
	end
end)

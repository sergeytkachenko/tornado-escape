-- Shop: магазин слідів. Відкривається кнопкою «Магазин» або клавішею B.
-- Сліди купуються за кубки, тягнуться за гравцем і дають буст до швидкості.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local shopRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop")

local player = Players.LocalPlayer

local DARK = Color3.fromRGB(20, 20, 30)
local BLUE = Color3.fromRGB(40, 120, 220)
local GREEN = Color3.fromRGB(40, 160, 80)
local GRAY = Color3.fromRGB(70, 70, 82)
local GOLD = Color3.fromRGB(255, 215, 60)

local function round(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

local gui = Instance.new("ScreenGui")
gui.Name = "ShopGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

-- Кнопка відкриття
local openButton = Instance.new("TextButton")
openButton.Name = "OpenShop"
openButton.AnchorPoint = Vector2.new(0, 0.5)
openButton.Position = UDim2.new(0, 12, 0.5, 0)
openButton.Size = UDim2.fromOffset(128, 40)
openButton.BackgroundColor3 = GOLD
openButton.TextColor3 = DARK
openButton.Font = Enum.Font.GothamBold
openButton.TextSize = 16
openButton.Text = "🛒 Магазин"
round(openButton, 10)
openButton.Parent = gui

-- Вікно магазину
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(460, 420)
panel.BackgroundColor3 = DARK
panel.BackgroundTransparency = 0.08
panel.Visible = false
round(panel, 14)
panel.Parent = gui

local scale = Instance.new("UISizeConstraint")
scale.MaxSize = Vector2.new(460, 420)
scale.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -150, 0, 30)
title.Font = Enum.Font.GothamBlack
title.TextSize = 22
title.TextColor3 = Color3.new(1, 1, 1)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "🛒 Магазин слідів"
title.Parent = panel

local balance = Instance.new("TextLabel")
balance.BackgroundTransparency = 1
balance.AnchorPoint = Vector2.new(1, 0)
balance.Position = UDim2.new(1, -56, 0, 10)
balance.Size = UDim2.fromOffset(90, 30)
balance.Font = Enum.Font.GothamBold
balance.TextSize = 20
balance.TextColor3 = GOLD
balance.TextXAlignment = Enum.TextXAlignment.Right
balance.Text = "🏆 0"
balance.Parent = panel

local closeButton = Instance.new("TextButton")
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -10, 0, 8)
closeButton.Size = UDim2.fromOffset(34, 34)
closeButton.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 18
closeButton.Text = "X"
round(closeButton, 8)
closeButton.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 50)
list.Size = UDim2.new(1, -24, 1, -92)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local message = Instance.new("TextLabel")
message.BackgroundTransparency = 1
message.AnchorPoint = Vector2.new(0, 1)
message.Position = UDim2.new(0, 16, 1, -8)
message.Size = UDim2.new(1, -32, 0, 26)
message.Font = Enum.Font.GothamMedium
message.TextSize = 15
message.TextColor3 = Color3.new(1, 1, 1)
message.TextXAlignment = Enum.TextXAlignment.Left
message.Text = "Кубки дають за втечу від торнадо"
message.Parent = panel

-- Рядки з товарами
local rows = {} -- [id] = { def, button }
local state = { owned = {}, equipped = "", cups = 0 }

local function refresh()
	balance.Text = "🏆 " .. state.cups
	local owned = {}
	for _, id in state.owned do
		owned[id] = true
	end
	for id, row in rows do
		local button = row.button
		if state.equipped == id then
			button.Text = "Зняти"
			button.BackgroundColor3 = GRAY
		elseif owned[id] then
			button.Text = "Одягнути"
			button.BackgroundColor3 = GREEN
		else
			button.Text = ("Купити %d 🏆"):format(row.def.price)
			button.BackgroundColor3 = state.cups >= row.def.price and BLUE or GRAY
		end
	end
end

local busy = false
local function request(action, id)
	if busy then
		return
	end
	busy = true
	local ok, result = pcall(function()
		return shopRemote:InvokeServer(action, id)
	end)
	busy = false
	if ok and type(result) == "table" then
		state = result
		if result.message then
			message.Text = result.message
			message.TextColor3 = result.ok and Color3.fromRGB(120, 255, 150) or Color3.fromRGB(255, 120, 120)
		end
		refresh()
	else
		message.Text = "Магазин зараз недоступний, спробуй ще раз"
		message.TextColor3 = Color3.fromRGB(255, 120, 120)
	end
end

for index, def in Config.TRAILS do
	local row = Instance.new("Frame")
	row.Name = def.id
	row.LayoutOrder = index
	row.Size = UDim2.new(1, -8, 0, 54)
	row.BackgroundColor3 = Color3.fromRGB(38, 38, 52)
	round(row, 10)
	row.Parent = list

	local preview = Instance.new("Frame")
	preview.AnchorPoint = Vector2.new(0, 0.5)
	preview.Position = UDim2.new(0, 10, 0.5, 0)
	preview.Size = UDim2.fromOffset(64, 16)
	preview.BackgroundColor3 = Color3.new(1, 1, 1)
	round(preview, 8)
	local gradient = Instance.new("UIGradient")
	gradient.Color = Config.colorSequence(def.colors)
	gradient.Parent = preview
	preview.Parent = row

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(86, 6)
	name.Size = UDim2.new(1, -236, 0, 22)
	name.Font = Enum.Font.GothamBold
	name.TextSize = 16
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = def.name
	name.Parent = row

	local boost = Instance.new("TextLabel")
	boost.BackgroundTransparency = 1
	boost.Position = UDim2.fromOffset(86, 28)
	boost.Size = UDim2.new(1, -236, 0, 20)
	boost.Font = Enum.Font.GothamMedium
	boost.TextSize = 14
	boost.TextColor3 = Color3.fromRGB(120, 255, 150)
	boost.TextXAlignment = Enum.TextXAlignment.Left
	boost.Text = ("⚡ +%d до швидкості бігу"):format(def.boost)
	boost.Parent = row

	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -10, 0.5, 0)
	button.Size = UDim2.fromOffset(130, 36)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 15
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = BLUE
	round(button, 8)
	button.Parent = row

	rows[def.id] = { def = def, button = button }

	button.Activated:Connect(function()
		local owned = table.find(state.owned, def.id) ~= nil
		if state.equipped == def.id then
			request("unequip", def.id)
		elseif owned then
			request("equip", def.id)
		else
			request("buy", def.id)
		end
	end)
end

local function setOpen(open)
	panel.Visible = open
	if open then
		request("get")
	end
end

openButton.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.B then
		setOpen(not panel.Visible)
	end
end)

-- Баланс оновлюється й тоді, коли кубки приходять за забіг
task.spawn(function()
	local cups = player:WaitForChild("leaderstats"):WaitForChild("Кубки")
	cups.Changed:Connect(function(value)
		state.cups = value
		refresh()
	end)
	state.cups = cups.Value
	refresh()
end)

refresh()

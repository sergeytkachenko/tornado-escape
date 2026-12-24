-- Shop: магазин із вкладками. Відкривається кнопкою «Магазин» або клавішею B.
-- Сліди дають буст до швидкості бігу, улюбленці множать приріст швидкості,
-- світи відкривають кращі бігові доріжки, переродження прискорює ріст назавжди.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
require(ReplicatedStorage:WaitForChild("Language")).install()
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))
local shopRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop")

local player = Players.LocalPlayer

local DARK = Color3.fromRGB(20, 20, 30)
local ROW = Color3.fromRGB(38, 38, 52)
local BLUE = Color3.fromRGB(40, 120, 220)
local GREEN = Color3.fromRGB(40, 160, 80)
local GRAY = Color3.fromRGB(70, 70, 82)
local GOLD = Color3.fromRGB(255, 215, 60)
local WHITE = Color3.new(1, 1, 1)
local GOOD = Color3.fromRGB(120, 255, 150)
local BAD = Color3.fromRGB(255, 120, 120)

local function round(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

local function text(parent, props)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = WHITE
	label.TextXAlignment = Enum.TextXAlignment.Left
	for k, v in props do
		label[k] = v
	end
	label.Parent = parent
	return label
end

local function button(parent, props)
	local b = Instance.new("TextButton")
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.TextColor3 = WHITE
	b.BackgroundColor3 = BLUE
	b.AutoButtonColor = true
	for k, v in props do
		b[k] = v
	end
	round(b, 8)
	b.Parent = parent
	return b
end

local gui = Instance.new("ScreenGui")
gui.Name = "ShopGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local openButton = button(gui, {
	Name = "OpenShop",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(128, 40),
	BackgroundColor3 = GOLD,
	TextColor3 = DARK,
	TextSize = 16,
	Text = "🛒 Shop",
})

-- Вікно магазину
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(480, 460)
panel.BackgroundColor3 = DARK
panel.BackgroundTransparency = 0.08
panel.Visible = false
round(panel, 14)
panel.Parent = gui
-- На телефоні екран нижчий за вікно: зменшуємо висоту, а список товарів гортається
local function fitPanel()
	local height = gui.AbsoluteSize.Y
	panel.Size = UDim2.fromOffset(480, if height > 0 then math.min(460, height - 12) else 460)
	local phone = height > 0 and height < Config.PHONE_HEIGHT
	openButton.AnchorPoint = Vector2.new(0, if phone then 0 else 0.5)
	openButton.Position = if phone then UDim2.fromOffset(12, 6) else UDim2.new(0, 12, 0.5, 0)
	openButton.Size = UDim2.fromOffset(if phone then 48 else 128, 40)
	openButton.Text = if phone then "🛒" else "🛒 Shop"
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
fitPanel()

text(panel, {
	Position = UDim2.fromOffset(16, 10),
	Size = UDim2.new(1, -170, 0, 30),
	Font = Enum.Font.GothamBlack,
	TextSize = 22,
	Text = "🛒 Shop",
})

local balance = text(panel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -56, 0, 10),
	Size = UDim2.fromOffset(110, 30),
	TextSize = 20,
	TextColor3 = GOLD,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "🏆 0",
})

local closeButton = button(panel, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 2),
	Size = UDim2.fromOffset(44, 44),
	BackgroundColor3 = Color3.fromRGB(200, 60, 60),
	TextSize = 18,
	Text = "X",
})

local message = text(panel, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 16, 1, -8),
	Size = UDim2.new(1, -32, 0, 26),
	Font = Enum.Font.GothamMedium,
	TextSize = 15,
	Text = "Escape the tornado to earn cups",
})

-- Вкладки
local TABS = {
	{ id = "trails", title = "Trails" },
	{ id = "pets", title = "Pets" },
	{ id = "worlds", title = "Worlds" },
	{ id = "trophies", title = "Trophies" },
	{ id = "rebirth", title = "🔁 Rebirth" },
}
local tabButtons = {}
local pages = {}
local currentTab = "trails"

local function showTab(id)
	currentTab = id
	for tabId, page in pages do
		page.Visible = tabId == id
	end
	for tabId, b in tabButtons do
		b.BackgroundColor3 = tabId == id and BLUE or GRAY
	end
end

for index, tab in TABS do
	local b = button(panel, {
		Position = UDim2.new((index - 1) / #TABS, index == 1 and 12 or 3, 0, 48),
		Size = UDim2.new(1 / #TABS, index == 1 and -15 or (index == #TABS and -15 or -6), 0, 42),
		TextScaled = true, -- вкладок п'ять, тож довга назва зменшується, а не обрізається
		Text = tab.title,
	})
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 14
	limit.Parent = b
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 4)
	padding.Parent = b
	tabButtons[tab.id] = b
	b.Activated:Connect(function()
		showTab(tab.id)
	end)

	local page = Instance.new("ScrollingFrame")
	page.Name = tab.id
	page.Position = UDim2.fromOffset(12, 96)
	page.Size = UDim2.new(1, -24, 1, -134)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 10
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new()
	page.Visible = false
	page.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page
	pages[tab.id] = page
end

-- Стан із сервера
local state = {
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

local refreshers = {}
local function refresh()
	balance.Text = "🏆 " .. state.cups
	for _, fn in refreshers do
		fn()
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
			message.TextColor3 = result.ok and GOOD or BAD
		end
		refresh()
	else
		message.Text = "The shop is not available, try again"
		message.TextColor3 = BAD
	end
end

-- Рядок товару: картинка-прев'ю, назва, опис і кнопка
local function makeRow(page, index, def, subtitle, buildPreview)
	local row = Instance.new("Frame")
	row.Name = def.id
	row.LayoutOrder = index
	row.Size = UDim2.new(1, -14, 0, 68)
	row.BackgroundColor3 = ROW
	round(row, 10)
	row.Parent = page

	local preview = Instance.new("Frame")
	preview.AnchorPoint = Vector2.new(0, 0.5)
	preview.Position = UDim2.new(0, 10, 0.5, 0)
	preview.Size = UDim2.fromOffset(64, 16)
	preview.BackgroundColor3 = WHITE
	round(preview, 8)
	preview.Parent = row
	buildPreview(preview)

	text(row, { Position = UDim2.fromOffset(86, 6), Size = UDim2.new(1, -236, 0, 22), Text = def.name })
	text(row, {
		Position = UDim2.fromOffset(86, 28),
		Size = UDim2.new(1, -236, 0, 34), -- довгий опис переходить на другий рядок
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = GOOD,
		Text = subtitle,
	})

	return button(row, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(130, 46),
	})
end

-- Товари, які можна купити, одягнути й зняти (сліди та улюбленці)
local function wearable(page, defs, ownedKey, equippedKey, actions, subtitle, buildPreview, wearText)
	for index, def in defs do
		local b = makeRow(page, index, def, subtitle(def), function(preview)
			buildPreview(preview, def)
		end)
		table.insert(refreshers, function()
			if state[equippedKey] == def.id then
				b.Text = "Take off"
				b.BackgroundColor3 = GRAY
			elseif table.find(state[ownedKey], def.id) then
				b.Text = wearText
				b.BackgroundColor3 = GREEN
			else
				b.Text = ("Buy %d 🏆"):format(def.price)
				b.BackgroundColor3 = state.cups >= def.price and BLUE or GRAY
			end
		end)
		b.Activated:Connect(function()
			if state[equippedKey] == def.id then
				request(actions.unequip, def.id)
			elseif table.find(state[ownedKey], def.id) then
				request(actions.equip, def.id)
			else
				request(actions.buy, def.id)
			end
		end)
	end
end

wearable(
	pages.trails,
	Config.TRAILS,
	"owned",
	"equipped",
	{ buy = "buy", equip = "equip", unequip = "unequip" },
	function(def)
		return ("⚡ +%d running speed"):format(def.boost)
	end,
	function(preview, def)
		local gradient = Instance.new("UIGradient")
		gradient.Color = Config.colorSequence(def.colors)
		gradient.Parent = preview
	end,
	"Wear"
)

wearable(
	pages.pets,
	Config.PETS,
	"pets",
	"petEquipped",
	{ buy = "buyPet", equip = "equipPet", unequip = "unequipPet" },
	function(def)
		return ("⚡ speed grows %s times faster"):format(tostring(def.mult))
	end,
	function(preview, def)
		-- Кружечок кольору улюбленця з «вушком» кольору акценту
		preview.Size = UDim2.fromOffset(40, 40)
		preview.Position = UDim2.new(0, 22, 0.5, 0)
		preview.BackgroundColor3 = def.color
		round(preview, 20)
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(14, 14)
		dot.Position = UDim2.fromOffset(28, -2)
		dot.BackgroundColor3 = def.accent
		round(dot, 7)
		dot.Parent = preview
	end,
	"Take along"
)

-- Світи й трофеї купуються один раз
local function oneTime(page, defs, ownedKey, action, subtitle)
	for index, def in defs do
		local b = makeRow(page, index, def, subtitle(def), function(preview)
			preview.BackgroundTransparency = 1
			preview.Size = UDim2.fromOffset(64, 40)
			text(preview, {
				Size = UDim2.fromScale(1, 1),
				TextSize = 30,
				TextXAlignment = Enum.TextXAlignment.Center,
				Text = def.icon,
			})
		end)
		table.insert(refreshers, function()
			if table.find(state[ownedKey], def.id) then
				b.Text = "Unlocked ✓"
				b.BackgroundColor3 = GRAY
			else
				b.Text = ("Buy %d 🏆"):format(def.price)
				b.BackgroundColor3 = state.cups >= def.price and BLUE or GRAY
			end
		end)
		b.Activated:Connect(function()
			if not table.find(state[ownedKey], def.id) then
				request(action, def.id)
			end
		end)
	end
end
oneTime(pages.worlds, Config.WORLDS, "worlds", "buyWorld", function(def)
	return ("Treadmills ×%d in the lobby and a track in this style"):format(def.mult)
end)
oneTime(pages.trophies, Config.TROPHIES, "trophies", "buyTrophy", function()
	return "A golden statue in the lobby with your name"
end)

-- Капелюхи не купують: їх дістають, утікши від торнадо, яке такий носить
for index, def in Config.HATS do
	local b = makeRow(
		pages.trophies,
		#Config.TROPHIES + index,
		def,
		("Beat the tornado at level %d"):format(def.level),
		function(preview)
			preview.BackgroundTransparency = 1
			preview.Size = UDim2.fromOffset(64, 40)
			text(preview, {
				Size = UDim2.fromScale(1, 1),
				TextSize = 30,
				TextXAlignment = Enum.TextXAlignment.Center,
				Text = def.icon,
			})
		end
	)
	table.insert(refreshers, function()
		if state.hatEquipped == def.id then
			b.Text = "Take off"
			b.BackgroundColor3 = GRAY
		elseif table.find(state.hats, def.id) then
			b.Text = "Wear"
			b.BackgroundColor3 = GREEN
		else
			b.Text = "🔒"
			b.BackgroundColor3 = GRAY
		end
	end)
	b.Activated:Connect(function()
		request(if state.hatEquipped == def.id then "unequipHat" else "equipHat", def.id)
	end)
end

-- Переродження
do
	local page = pages.rebirth
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -8, 0, 250)
	card.BackgroundColor3 = ROW
	round(card, 10)
	card.Parent = page

	local title = text(card, {
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -28, 0, 26),
		TextSize = 20,
		Text = ("🔁 Rebirths: %d"):format(0),
	})
	text(card, {
		Position = UDim2.fromOffset(14, 42),
		Size = UDim2.new(1, -28, 0, 84),
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "Your speed drops to zero, but from then on it grows 100% faster, forever. "
			.. "Cups, trails, pets and worlds stay.",
	})
	local need = text(card, {
		Position = UDim2.fromOffset(14, 132),
		Size = UDim2.new(1, -28, 0, 44),
		Font = Enum.Font.GothamMedium,
		TextSize = 15,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = GOOD,
		Text = "",
	})
	local go = button(card, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(220, 42),
		TextSize = 17,
		Text = "Rebirth",
	})

	local speedValue
	local function show()
		local speed = speedValue and speedValue.Value or state.speed
		local ready = speed >= state.rebirthNeed
		title.Text = ("🔁 Rebirths: %d"):format(state.rebirths)
		need.Text = ("You need %d ⚡ speed, you have %d. Rebirth multiplier now: x%d"):format(
			state.rebirthNeed,
			speed,
			1 + state.rebirths * Config.REBIRTH_BONUS
		)
		need.TextColor3 = ready and GOOD or BAD
		go.BackgroundColor3 = ready and GREEN or GRAY
	end
	table.insert(refreshers, show)
	go.Activated:Connect(function()
		request("rebirth", "")
	end)
	task.spawn(function()
		speedValue = player:WaitForChild("leaderstats"):WaitForChild("Speed")
		speedValue.Changed:Connect(function()
			if panel.Visible and currentTab == "rebirth" then
				show()
			end
		end)
	end)
end

Ui.window(panel)
local function setOpen(open)
	panel.Visible = open
	if open then
		request("get", "")
	end
end

openButton.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)

-- Під час забігу на телефоні магазин не закриває дорогу (атрибут ставить HUD)
player:GetAttributeChangedSignal("PhoneRace"):Connect(function()
	local racing = player:GetAttribute("PhoneRace") == true
	openButton.Visible = not racing
	if racing then
		setOpen(false)
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Enum.KeyCode.B then
		setOpen(not panel.Visible)
	end
end)

-- Біля прилавка крамнички в лобі з'являється кнопка, яка відкриває магазин
task.spawn(function()
	local counter = workspace:WaitForChild("Map"):WaitForChild("Landmarks"):WaitForChild("ShopCounter")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenShop"
	prompt.ActionText = "Open the shop"
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = counter
	prompt.Triggered:Connect(function()
		setOpen(true)
	end)
end)

-- Баланс оновлюється й тоді, коли кубки приходять за забіг
task.spawn(function()
	local cups = player:WaitForChild("leaderstats"):WaitForChild("Cups")
	cups.Changed:Connect(function(value)
		state.cups = value
		refresh()
	end)
	state.cups = cups.Value
	refresh()
end)

showTab("trails")
refresh()

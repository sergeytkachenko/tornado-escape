-- Gifts: вікно з подарунками. Угорі календар на сім днів поспіль, унизу три подарунки за гру сьогодні.
-- Щоденну нагороду дає сервер сам, коли гравець заходить. Подарунок за гру відкриває кнопка, а час перевіряє сервер.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))
local shopRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop")
local player = Players.LocalPlayer
local make, makeText = Ui.make, Ui.makeText

local DARK = Color3.fromRGB(20, 20, 30)
local EMPTY = Color3.fromRGB(52, 54, 72)
local PINK = Color3.fromRGB(225, 80, 130)
local GREEN = Color3.fromRGB(40, 160, 80)
local GOLD = Color3.fromRGB(255, 215, 60)
local WHITE = Color3.new(1, 1, 1)

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "GiftsGui", ResetOnSpawn = false, DisplayOrder = 5 })
local openButton = make("TextButton", gui, {
	Name = "OpenGifts",
	BackgroundColor3 = PINK,
	TextColor3 = WHITE,
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	Text = "🎁",
}, 10)

local panel = make("Frame", gui, {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(440, 290),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.08,
	Visible = false,
}, 14)
Ui.window(panel)

local function heading(text, y, size, color)
	return makeText("TextLabel", panel, {
		Position = UDim2.fromOffset(16, y),
		Size = UDim2.new(1, -76, 0, size + 6),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		Text = text,
	}, size)
end
heading("🎁 Gifts", 8, 22, WHITE)

-- Запросити друга: вікно запрошення показує сам Roblox. Кому Roblox запрошувати не дозволяє, той кнопки не бачить.
local inviteButton = makeText("TextButton", panel, {
	Name = "Invite",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -56, 0, 4),
	Size = UDim2.fromOffset(206, 40),
	BackgroundTransparency = 0,
	Visible = false,
}, 15, 10)
make("UIPadding", inviteButton, { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })
local canInvite = false
local function refreshInvite()
	local friend = player:GetAttribute("FriendHere") == true
	inviteButton.Visible = canInvite or friend
	inviteButton.BackgroundColor3 = if friend then GREEN else Color3.fromRGB(40, 120, 220)
	inviteButton.Text = (if friend then "🤝 A friend is here: +%d 🏆" else "🤝 Play with a friend: +%d 🏆"):format(Config.FRIEND_CUPS)
end
player:GetAttributeChangedSignal("FriendHere"):Connect(refreshInvite)
refreshInvite()
task.spawn(function()
	local ok, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	canInvite = ok and can == true
	refreshInvite()
end)
inviteButton.Activated:Connect(function()
	if canInvite then
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	end
end)
heading("Come every day: a bigger gift each time", 46, 16, GOLD)
heading("Play and open gifts", 166, 16, GOLD)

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

-- Клітинки стоять рядком однакової ширини
local function cellRow(name, count, y, height, class)
	local row = make("Frame", panel, {
		Name = name,
		Position = UDim2.fromOffset(12, y),
		Size = UDim2.new(1, -24, 0, height),
		BackgroundTransparency = 1,
	})
	local cells = {}
	for i = 1, count do
		cells[i] = make(class, row, {
			Name = "Cell" .. i,
			Position = UDim2.new((i - 1) / count, 3, 0, 0),
			Size = UDim2.new(1 / count, -6, 1, 0),
			BackgroundColor3 = EMPTY,
		}, 10)
	end
	return cells
end

local function cellText(cell, name, y, height, size, color)
	return makeText("TextLabel", cell, {
		Name = name,
		Position = UDim2.new(0, 2, y, 0),
		Size = UDim2.new(1, -4, height, 0),
		TextColor3 = color,
	}, size)
end

local days = {}
for day, cell in cellRow("Calendar", Config.DAILY_MAX_STREAK, 72, 84, "Frame") do
	local top = cellText(cell, "Day", 0.04, 0.38, 22, WHITE)
	cellText(cell, "Cups", 0.42, 0.28, 16, GOLD).Text = ("+%d 🏆"):format(day * Config.DAILY_CUPS_PER_DAY)
	cellText(cell, "Speed", 0.7, 0.24, 13, WHITE).Text = ("+%d ⚡"):format(day * Config.DAILY_SPEED_PER_DAY)
	local stroke = make("UIStroke", cell, { Color = GOLD, Thickness = 3, Enabled = false })
	days[day] = { cell = cell, top = top, stroke = stroke }
end

local gifts = {}
for i, cell in cellRow("Boxes", #Config.GIFTS, 192, 86, "TextButton") do
	cell.Text = ""
	gifts[i] = {
		cell = cell,
		icon = cellText(cell, "Icon", 0.06, 0.5, 34, WHITE),
		note = cellText(cell, "Note", 0.6, 0.32, 18, GOLD),
	}
end

-- Календар: минулі дні й сьогоднішній із галочкою, сьогоднішній ще й у золотій рамці
local function refreshDays()
	local streak = player:GetAttribute("DailyStreak") or 0
	for day, item in days do
		item.top.Text = if day <= streak then "✅" else tostring(day)
		item.cell.BackgroundColor3 = if day <= streak then GREEN else EMPTY
		item.stroke.Enabled = day == streak
	end
end

-- Скільки секунд до наступного подарунка. nil — на сьогодні все.
local function secondsLeft()
	local at = player:GetAttribute("GiftAt") or 0
	return if at > 0 then math.max(0, math.ceil(at - workspace:GetServerTimeNow())) else nil
end

local function refreshGifts()
	local taken = player:GetAttribute("Gifts") or 0
	local left = secondsLeft()
	local clock = if left then ("%d:%02d"):format(left // 60, left % 60) else ""
	for i, item in gifts do
		local current = i == taken + 1
		local ready = current and left == 0
		item.icon.Text = if i <= taken then "✅" else "🎁"
		item.icon.TextTransparency = if i <= taken + 1 then 0 else 0.6
		item.note.Text = if ready then "Open!" elseif current then clock else ("+%d 🏆"):format(Config.GIFTS[i])
		item.cell.BackgroundColor3 = if i <= taken then GREEN elseif ready then PINK else EMPTY
	end
	-- Кнопка на екрані сама каже, скільки лишилось, і стає золотою, коли подарунок готовий
	openButton.Text = if left == 0 then "🎁 Open!" elseif left then "🎁 " .. clock else "🎁 ✅"
	openButton.BackgroundColor3 = if left == 0 then GOLD else PINK
	openButton.TextColor3 = if left == 0 then DARK else WHITE
end

local busy = false
for i, item in gifts do
	item.cell.Activated:Connect(function()
		if busy or i ~= (player:GetAttribute("Gifts") or 0) + 1 or secondsLeft() ~= 0 then
			return
		end
		busy = true
		pcall(function()
			shopRemote:InvokeServer("gift", "")
		end)
		busy = false
		refreshGifts()
	end)
end

local function layout()
	local height = gui.AbsoluteSize.Y
	local phone = height > 0 and height < Config.PHONE_HEIGHT
	-- На телефоні кнопка стоїть угорі праворуч, під кнопкою звуку
	openButton.AnchorPoint = if phone then Vector2.new(1, 0) else Vector2.new(0, 0.5)
	openButton.Position = if phone then UDim2.new(1, -12, 0, 56) else UDim2.new(0, 12, 0.5, 138)
	openButton.Size = if phone then UDim2.fromOffset(90, 40) else UDim2.fromOffset(150, 40)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
closeButton.Activated:Connect(function()
	panel.Visible = false
end)
-- Під час забігу на телефоні вікно й кнопка не закривають дорогу (атрибут ставить HUD)
player:GetAttributeChangedSignal("PhoneRace"):Connect(function()
	local racing = player:GetAttribute("PhoneRace") == true
	openButton.Visible = not racing
	if racing then
		panel.Visible = false
	end
end)

player:GetAttributeChangedSignal("DailyStreak"):Connect(refreshDays)
refreshDays()
while true do
	refreshGifts()
	task.wait(0.5)
end

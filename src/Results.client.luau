-- Results: таблиця після забігу. Місце, хто, час або відстань, кубки. З'являється вже в лобі, збоку, і сама зникає.
-- Рядки рахує сервер (атрибут Results у ReplicatedStorage). Бачать її лише ті, хто біг.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Ui = require(ReplicatedStorage:WaitForChild("Ui"))
local player = Players.LocalPlayer
local make, makeText = Ui.make, Ui.makeText

local SHOW_TIME = 9 -- скільки секунд видно таблицю
local MAX_ROWS = 5
local MEDALS = { "🥇", "🥈", "🥉" }
local DARK = Color3.fromRGB(20, 20, 30)
local GOLD = Color3.fromRGB(255, 215, 60)
local WHITE = Color3.new(1, 1, 1)
local MINE = Color3.fromRGB(40, 120, 220)

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "ResultsGui", ResetOnSpawn = false })
local panel = make("Frame", gui, {
	Name = "Panel",
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.12,
	Visible = false,
}, 12)
makeText("TextLabel", panel, {
	Name = "Title",
	Position = UDim2.fromOffset(10, 4),
	Size = UDim2.new(1, -20, 0, 26),
	TextColor3 = GOLD,
	Text = "🏁 Results",
}, 18)

local ROW = 26
local rows = {}
for i = 1, MAX_ROWS do
	local row = make("Frame", panel, {
		Name = "Row" .. i,
		Position = UDim2.fromOffset(6, 32 + (i - 1) * ROW),
		Size = UDim2.new(1, -12, 0, ROW - 2),
		BackgroundColor3 = MINE,
	}, 6)
	local function cell(name, x, width, align, color)
		return makeText("TextLabel", row, {
			Name = name,
			Position = UDim2.new(x, 2, 0, 3),
			Size = UDim2.new(width, -4, 1, -6),
			TextXAlignment = align,
			TextColor3 = color,
		}, 15)
	end
	local who = cell("Who", 0.12, 0.42, Enum.TextXAlignment.Left, WHITE)
	who.AutoLocalize = false -- імена гравців не перекладаємо
	rows[i] = {
		frame = row,
		place = cell("Place", 0, 0.12, Enum.TextXAlignment.Center, WHITE),
		who = who,
		score = cell("Score", 0.54, 0.26, Enum.TextXAlignment.Right, WHITE),
		cups = cell("Cups", 0.8, 0.2, Enum.TextXAlignment.Right, GOLD),
	}
end

local function layout()
	local height = gui.AbsoluteSize.Y
	local phone = height > 0 and height < Config.PHONE_HEIGHT
	-- На телефоні таблиця стоїть ліворуч під кнопками, на комп'ютері — у правому нижньому куті
	panel.AnchorPoint = if phone then Vector2.new(0, 0) else Vector2.new(1, 1)
	panel.Position = if phone then UDim2.fromOffset(12, 52) else UDim2.new(1, -12, 1, -12)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local function fill(list, mine)
	-- Показуємо перших п'ять, а якщо гравець нижче, то його рядок стоїть останнім зі справжнім місцем
	local shown = {}
	for place = 1, math.min(MAX_ROWS, #list) do
		shown[place] = place
	end
	if mine > MAX_ROWS then
		shown[MAX_ROWS] = mine
	end
	for i, row in rows do
		local place = shown[i]
		local item = place and list[place]
		row.frame.Visible = item ~= nil
		if item then
			row.frame.BackgroundTransparency = if place == mine then 0.2 else 1
			row.place.Text = if item.order and MEDALS[place] then MEDALS[place] else tostring(place)
			row.who.Text = item.name
			row.score.Text = if item.time
				then (if item.record then "⭐ %.1f s" else "%.1f s"):format(item.time)
				else (if item.record then "⭐ %d m" else "%d m"):format(item.meters)
			row.cups.Text = if item.cups then ("+%d 🏆"):format(item.cups) else ""
		end
	end
	panel.Size = UDim2.fromOffset(290, 38 + #shown * ROW)
end

local function onTrack()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root.Position.Z > Config.START_Z - 150
end

local token = 0
ReplicatedStorage:GetAttributeChangedSignal("Results"):Connect(function()
	local ok, data = pcall(function()
		return HttpService:JSONDecode(ReplicatedStorage:GetAttribute("Results"))
	end)
	if not ok or type(data) ~= "table" or type(data.rows) ~= "table" then
		return
	end
	local mine
	for place, item in data.rows do
		if item.id == player.UserId then
			mine = place
		end
	end
	if not mine then
		return -- цей гравець не біг
	end
	token += 1
	local my = token
	fill(data.rows, mine)
	-- Чекаємо, доки гравець повернеться в лобі, щоб таблиця не закривала трасу
	local waited = 0
	while onTrack() and waited < 12 do
		waited += task.wait(0.2)
	end
	if my ~= token then
		return
	end
	panel.Visible = true
	task.wait(SHOW_TIME)
	if my == token then
		panel.Visible = false
	end
end)
ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RoundStart").OnClientEvent:Connect(function()
	token += 1
	panel.Visible = false
end)

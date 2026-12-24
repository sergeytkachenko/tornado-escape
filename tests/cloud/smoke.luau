-- Хмарний димовий тест. Його запускає tools/roblox_cloud.py у Roblox Open Cloud на щойно збереженій,
-- ще не опублікованій версії місця. Гравців і фізики тут немає, а скрипти місця самі не стартують,
-- тому код сервера вставляється нижче (на місце мітки) і запускається вручну.
--
-- Перевіряє: дерево гри, Config у справжньому рушії, чи сервер стартує без помилок і будує карту.
-- Не перевіряє: забіги з гравцями, фізику, вигляд, звук, клієнтські скрипти.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local pass, fail, failed = 0, 0, {}

local function check(name, cond, detail)
	if cond then
		pass += 1
		print("[S] ok " .. name)
	else
		fail += 1
		table.insert(failed, name .. (detail and (" | " .. tostring(detail)) or ""))
		print("[S] FAIL " .. name .. " | " .. tostring(detail or ""))
	end
end

local function finish()
	print(("[S] DONE pass=%d fail=%d"):format(pass, fail))
	return { pass = pass, fail = fail, failed = failed }
end

-- 1. Дерево гри --------------------------------------------------------
print("[S] stage tree")
local starterScripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
local expected = {
	{ ReplicatedStorage, "Config", "ModuleScript" },
	{ ReplicatedStorage, "Hats", "ModuleScript" },
	{ ReplicatedStorage, "Ui", "ModuleScript" },
	{ ServerScriptService, "GameManager", "Script" },
	{ ServerScriptService, "Admin", "Script" },
	{ starterScripts, "HUD", "LocalScript" },
	{ starterScripts, "TornadoFX", "LocalScript" },
	{ starterScripts, "Shop", "LocalScript" },
	{ starterScripts, "TreadmillFX", "LocalScript" },
	{ starterScripts, "Trampoline", "LocalScript" },
	{ starterScripts, "Stickers", "LocalScript" },
	{ starterScripts, "Ghost", "LocalScript" },
	{ starterScripts, "Gifts", "LocalScript" },
	{ starterScripts, "Results", "LocalScript" },
	{ starterScripts, "Smash", "LocalScript" },
	{ starterScripts, "ShiftLock", "LocalScript" },
	{ starterScripts, "Fly", "LocalScript" },
}
for _, row in expected do
	local parent, name, class = row[1], row[2], row[3]
	local found = parent and parent:FindFirstChild(name)
	check("є " .. name, found ~= nil and found.ClassName == class, found and found.ClassName or "немає")
end
for _, parent in { ReplicatedStorage, ServerScriptService, starterScripts } do
	if parent then
		for _, child in parent:GetChildren() do
			check("без тестових скриптів: " .. child.Name, not string.find(child.Name, "Test"))
		end
	end
end

-- 2. Config у справжньому рушії ----------------------------------------
print("[S] stage config")
local configModule = ReplicatedStorage:FindFirstChild("Config")
local okConfig, Config = pcall(require, configModule)
check("Config завантажується", okConfig and type(Config) == "table", not okConfig and Config or nil)
if not okConfig or type(Config) ~= "table" then
	return finish()
end
check("кольори слідів справжні", typeof(Config.TRAILS[1].colors[1]) == "Color3")
for i, trail in Config.TRAILS do
	local okSeq, seq = pcall(Config.colorSequence, trail.colors)
	check(("слід %d: кольори складаються"):format(i), okSeq and typeof(seq) == "ColorSequence", not okSeq and seq or nil)
end
local powers = {}
for z = 1, 10 do
	powers[Config.gemPower("rainbow", z)] = true
end
check("веселковий камінь дає всі п'ять сил і не себе", powers.strength and powers.jelly and powers.ice and powers.gravity and powers.magic and not powers.rainbow)
check("швидкість новачка 16", Config.walkSpeedFor(0, 0) == 16)

-- 3. Сервер стартує ----------------------------------------------------
print("[S] stage server")
local okHats, Hats = pcall(require, ReplicatedStorage:FindFirstChild("Hats"))
check("Hats завантажується", okHats, Hats)
if okHats then
	for _, def in Config.HATS do
		local okBuild, pieces = pcall(Hats.build, def.id, 1, nil)
		check("капелюх будується: " .. def.id, okBuild and #pieces > 0, pieces)
	end
end

local function gameManagerMain()
	--[[GAMEMANAGER_SOURCE]]
end

local serverError = nil
task.spawn(function()
	local ok, err = xpcall(gameManagerMain, debug.traceback)
	if not ok then
		serverError = err
	end
end)

-- Сервер будує карту одразу, а далі крутить нескінченний цикл раундів. Даємо йому кілька секунд.
local statusValue
local started = os.clock()
while os.clock() - started < 20 do
	task.wait(0.5)
	statusValue = ReplicatedStorage:FindFirstChild("Status")
	if serverError or (statusValue and statusValue.Value ~= "") then
		break
	end
end
check("сервер стартував без помилок", serverError == nil, serverError)

local map = workspace:FindFirstChild("Map")
check("карта збудована", map ~= nil)
if map then
	local treadmills = map:FindFirstChild("Treadmills")
	local count = treadmills and #treadmills:GetChildren() or 0
	check("бігові доріжки стоять", count >= Config.TREADMILL_COUNT, ("%d із %d"):format(count, Config.TREADMILL_COUNT))
	local landmarks = map:FindFirstChild("Landmarks")
	local trampolines = landmarks and landmarks:FindFirstChild("Trampolines")
	check("крамничка в лобі стоїть", landmarks ~= nil and landmarks:FindFirstChild("ShopCounter") ~= nil)
	check("батути в лобі стоять", trampolines ~= nil and #trampolines:GetChildren() == 3)
	local plaza = map:FindFirstChild("TrophyPlaza")
	check("площа трофеїв стоїть", plaza ~= nil and plaza:FindFirstChild(Config.TROPHIES[#Config.TROPHIES].id) ~= nil)
	local lighting = game:GetService("Lighting")
	check("світло: сяйво, промені й кольори", lighting:FindFirstChildOfClass("BloomEffect") ~= nil and lighting:FindFirstChildOfClass("SunRaysEffect") ~= nil and lighting:FindFirstChild("Daylight") ~= nil)
	check("хмари на небі", workspace.Terrain:FindFirstChildOfClass("Clouds") ~= nil)
	local obstacles = game:GetService("CollectionService"):GetTagged("Obstacle")
	check("перешкоди на трасі мають мітку для ударів", #obstacles >= 20, #obstacles)
	local light, empty = 0, 0
	for _, item in obstacles do
		if item:GetAttribute("Light") then
			light += 1
			empty += if #item:GetChildren() < 3 then 1 else 0
		end
	end
	check("легкі речі на трасі стоять і мають шматки", light >= 40 and empty == 0, ("%d, порожніх %d"):format(light, empty))
	check("карта не порожня", #map:GetDescendants() > 200, #map:GetDescendants())
end

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
check("є папка Remotes", remotes ~= nil)
if remotes then
	for _, name in { "Notify", "Sfx", "Flung", "Gust", "RoundStart", "TrainHit", "Smash", "Shop" } do
		check("Remotes." .. name, remotes:FindFirstChild(name) ~= nil)
	end
end

local level = ReplicatedStorage:FindFirstChild("Level")
check("рівень торнадо починається з 1", level ~= nil and level.Value == 1, level and level.Value)
check("рядок стану заповнений", statusValue ~= nil and statusValue.Value ~= "", statusValue and statusValue.Value)

-- Цикл раундів живий: рядок стану міняється щосекунди
if statusValue and not serverError then
	local before = statusValue.Value
	task.wait(2.5)
	check("відлік до забігу йде", statusValue.Value ~= before, before)
	check("сервер не впав за цей час", serverError == nil, serverError)
end

return finish()

-- Config: весь баланс гри в одному місці
local Config = {
	-- Раунди
	INTERMISSION = 20, -- секунд тренування в лобі між забігами
	ROUND_MAX_TIME = 150, -- максимальна тривалість забігу

	-- Карта
	LOBBY_SIZE = 400,
	START_Z = 400,
	TRACK_LENGTH = 4000, -- довжина траси (студи)
	TRACK_WIDTH = 90,
	GROUND_WIDTH = 520, -- ширина землі з деревами й будинками вздовж траси
	JUMP_BAR_STEP = 150, -- відстань між бар'єрами, через які треба стрибати

	-- Торнадо
	TORNADO_START_SPEED = 20,
	TORNADO_ACCEL = 1.2, -- прискорення (студ/с²)
	TORNADO_MAX_SPEED = 160,
	TORNADO_START_GAP = 120, -- наскільки позаду гравців з'являється
	TORNADO_RADIUS = 22, -- зона ураження перед центром торнадо
	TORNADO_HEIGHT = 200,
	TORNADO_BASE_RADIUS = 16,
	TORNADO_TOP_RADIUS = 80,
	LEVEL_ACCEL_STEP = 0.15, -- +15% прискорення за кожен рівень

	-- Швидкість гравця
	BASE_WALKSPEED = 16,
	SPEED_TO_WALKSPEED = 0.1, -- 10 очок швидкості = +1 WalkSpeed
	MAX_WALKSPEED = 250,
	RUN_GAIN = 1, -- очок за тік звичайного бігу
	TREADMILL_GAIN = 20, -- очок за тік бігу на біговій доріжці
	TREADMILL_COUNT = 12,
	RUN_TICK = 0.5,
	CUP_MULT_BONUS = 0.1, -- кожен зароблений кубок дає +10% до приросту швидкості (витрачені теж рахуються)
	CUPS_PER_LEVEL = 1, -- кубків за втечу = рівень торнадо × це число
	DISTANCE_PER_BONUS = 20, -- +1 швидкість за кожні 20 студ, пробігти до смерті
	FINISH_BONUS = 80, -- бонус за фініш (множиться на рівень)

	-- Збереження
	DATASTORE_NAME = "TornadoEscape_v1",
	AUTOSAVE_INTERVAL = 60,
}

-- Магазин: сліди, які тягнуться за гравцем. Ціна в кубках, boost = додаток до швидкості бігу (WalkSpeed).
Config.TRAILS = {
	{ id = "white", name = "Білий слід", price = 1, boost = 2, colors = { Color3.fromRGB(255, 255, 255) } },
	{
		id = "fire",
		name = "Вогняний слід",
		price = 3,
		boost = 4,
		colors = { Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 120, 20), Color3.fromRGB(200, 30, 20) },
	},
	{
		id = "ice",
		name = "Крижаний слід",
		price = 5,
		boost = 7,
		colors = { Color3.fromRGB(230, 250, 255), Color3.fromRGB(90, 200, 255), Color3.fromRGB(40, 90, 230) },
	},
	{
		id = "toxic",
		name = "Токсичний слід",
		price = 8,
		boost = 10,
		colors = { Color3.fromRGB(200, 255, 80), Color3.fromRGB(60, 220, 60), Color3.fromRGB(20, 120, 60) },
	},
	{
		id = "rainbow",
		name = "Веселковий слід",
		price = 12,
		boost = 15,
		colors = {
			Color3.fromRGB(255, 60, 60),
			Color3.fromRGB(255, 160, 40),
			Color3.fromRGB(255, 240, 60),
			Color3.fromRGB(70, 220, 90),
			Color3.fromRGB(60, 160, 255),
			Color3.fromRGB(150, 80, 255),
		},
	},
	{
		id = "gold",
		name = "Золотий слід",
		price = 20,
		boost = 22,
		colors = { Color3.fromRGB(255, 245, 170), Color3.fromRGB(255, 200, 50), Color3.fromRGB(200, 130, 20) },
	},
}

function Config.colorSequence(colors)
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local keypoints = {}
	for i, color in colors do
		table.insert(keypoints, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(keypoints)
end

return Config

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
	JUMP_BAR_STEP = 150, -- відстань між рядами перешкод на дорозі (колись тут були ще й бар'єри, звідси назва)
	TRAMPOLINE_JUMP = 85, -- з якою швидкістю батут у лобі підкидає вгору (85 — це приблизно 18 студів)

	-- Торнадо: що вищий рівень, то швидше стартує, розганяється й мчить (див. Config.tornadoStats)
	TORNADO_BASE_START = 20,
	TORNADO_START_PER_LEVEL = 3,
	TORNADO_BASE_MAX = 60,
	TORNADO_MAX_PER_LEVEL = 18, -- +18 до найбільшої швидкості за кожен рівень
	TORNADO_RAMP_TIME = 10, -- за скільки секунд торнадо розганяється до найбільшої швидкості
	TORNADO_START_GAP = 120, -- наскільки позаду гравців з'являється
	TORNADO_RADIUS = 22, -- зона ураження перед центром торнадо
	TORNADO_HEIGHT = 200,
	TORNADO_BASE_RADIUS = 16,
	TORNADO_TOP_RADIUS = 80,

	-- Швидкість гравця
	BASE_WALKSPEED = 16,
	-- Швидкість бігу = 16 + 7 × (очки швидкості ^ 0.29): перші очки дають багато, наступні дедалі менше
	WALK_CURVE_MULT = 7,
	WALK_CURVE_POWER = 0.29,
	MAX_WALKSPEED = 400,
	STUN_FACTOR = 0.35, -- у скільки разів повільніше біжить гравець, якого зачепила блискавка чи смерч
	RUN_GAIN = 1, -- очок за тік звичайного бігу
	TREADMILL_GAIN = 20, -- очок за тік бігу на біговій доріжці
	TREADMILL_COUNT = 12,
	RUN_TICK = 0.5,
	CUP_MULT_BONUS = 0.1, -- кожен зароблений кубок дає +10% до приросту швидкості (витрачені теж рахуються)
	CUPS_PER_LEVEL = 1, -- кубків за втечу = рівень торнадо × це число
	DISTANCE_PER_BONUS = 20, -- +1 швидкість за кожні 20 студ, пробігти до смерті
	FINISH_BONUS = 80, -- бонус за фініш (множиться на рівень)

	-- Переродження: скидає швидкість, зате вона назавжди росте швидше
	REBIRTH_BASE = 100000, -- скільки очок швидкості треба для першого переродження (для n-го: n × це число)
	REBIRTH_BONUS = 1, -- кожне переродження додає +100% до приросту швидкості

	-- Щоденна нагорода: за кожен день поспіль більше (до 7 днів)
	DAILY_CUPS_PER_DAY = 1,
	DAILY_SPEED_PER_DAY = 300,
	DAILY_MAX_STREAK = 7,

	-- Навчання новачка: у старих збереженнях, зроблених до появи навчання, його не показуємо тим, хто вже грав
	TUTORIAL_SKIP_SPEED = 1000, -- стільки очок швидкості означає «вже грав»

	-- Екран
	PHONE_HEIGHT = 500, -- нижчий за це екран вважаємо телефоном: панелі там менші й не закривають дорогу

	-- Збереження
	DATASTORE_NAME = "TornadoEscape_v1",
	AUTOSAVE_INTERVAL = 60,
}

-- Магазин: сліди, які тягнуться за гравцем. Ціна в кубках, boost = додаток до швидкості бігу (WalkSpeed).
Config.TRAILS = {
	{ id = "white", name = "White trail", price = 1, boost = 2, colors = { Color3.fromRGB(255, 255, 255) } },
	{
		id = "fire",
		name = "Fire trail",
		price = 3,
		boost = 4,
		colors = { Color3.fromRGB(255, 230, 90), Color3.fromRGB(255, 120, 20), Color3.fromRGB(200, 30, 20) },
	},
	{
		id = "ice",
		name = "Ice trail",
		price = 5,
		boost = 7,
		colors = { Color3.fromRGB(230, 250, 255), Color3.fromRGB(90, 200, 255), Color3.fromRGB(40, 90, 230) },
	},
	{
		id = "toxic",
		name = "Toxic trail",
		price = 8,
		boost = 10,
		colors = { Color3.fromRGB(200, 255, 80), Color3.fromRGB(60, 220, 60), Color3.fromRGB(20, 120, 60) },
	},
	{
		id = "rainbow",
		name = "Rainbow trail",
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
		name = "Gold trail",
		price = 20,
		boost = 22,
		colors = { Color3.fromRGB(255, 245, 170), Color3.fromRGB(255, 200, 50), Color3.fromRGB(200, 130, 20) },
	},
	{
		id = "star",
		name = "Star trail",
		price = 35,
		boost = 30,
		colors = { Color3.fromRGB(200, 225, 255), Color3.fromRGB(125, 95, 255), Color3.fromRGB(45, 25, 120) },
	},
	{
		id = "candy",
		name = "Candy trail",
		price = 60,
		boost = 40,
		colors = { Color3.fromRGB(255, 250, 250), Color3.fromRGB(255, 140, 200), Color3.fromRGB(130, 235, 215) },
	},
}

-- Улюбленці: бігають поруч і множать приріст швидкості. Купуються за кубки.
Config.PETS = {
	{ id = "dog", name = "Puppy", price = 5, mult = 1.5, kind = "dog", color = Color3.fromRGB(196, 140, 84), accent = Color3.fromRGB(120, 78, 44) },
	{ id = "cat", name = "Kitty", price = 15, mult = 2, kind = "cat", color = Color3.fromRGB(240, 160, 60), accent = Color3.fromRGB(255, 240, 220) },
	{ id = "bunny", name = "Bunny", price = 40, mult = 3, kind = "bunny", color = Color3.fromRGB(245, 245, 250), accent = Color3.fromRGB(255, 160, 190) },
	{ id = "husky", name = "Husky", price = 65, mult = 4, kind = "dog", color = Color3.fromRGB(140, 155, 180), accent = Color3.fromRGB(60, 65, 80) },
	{ id = "dragon", name = "Baby dragon", price = 100, mult = 5, kind = "dragon", color = Color3.fromRGB(70, 190, 90), accent = Color3.fromRGB(255, 120, 40) },
	{ id = "icedragon", name = "Ice dragon", price = 160, mult = 6, kind = "dragon", color = Color3.fromRGB(120, 200, 255), accent = Color3.fromRGB(240, 250, 255) },
	{ id = "unicorn", name = "Unicorn", price = 250, mult = 8, kind = "unicorn", color = Color3.fromRGB(250, 240, 255), accent = Color3.fromRGB(255, 120, 220) },
}

-- Світи: відкривають у лобі свої бігові доріжки (приріст × mult) і забіги трасою в цьому стилі
Config.WORLDS = {
	{ id = "desert", name = "Desert", icon = "🏜️", price = 10, mult = 3 },
	{ id = "winter", name = "Winter", icon = "❄️", price = 40, mult = 8 },
	{ id = "city", name = "City", icon = "🏙️", price = 120, mult = 20 },
}

-- Трофеї: статуї на площі в лобі для тих, хто вже все купив. Ні швидкості, ні множника не дають, лише славу.
Config.TROPHIES = {
	{ id = "cup", name = "Golden cup", icon = "🏆", price = 300 },
	{ id = "tornado", name = "Golden tornado", icon = "🌪️", price = 600 },
	{ id = "crown", name = "Golden crown", icon = "👑", price = 1200 },
}

-- Капелюхи: торнадо носить їх, починаючи з рівня level. Хто від нього втік, отримує такий самий назавжди.
-- slot: face — на обличчі, head — на голові. Торнадо носить по одному найстаршому з кожного. Форму описує Hats.
Config.HATS = {
	{ id = "glasses", name = "Sunglasses", icon = "🕶️", level = 3, slot = "face" },
	{ id = "pirate", name = "Pirate hat", icon = "⚓", level = 5, slot = "head" },
	{ id = "crown", name = "Royal crown", icon = "👑", level = 10, slot = "head" },
}

-- Випадкові події забігу: назва, яку бачать гравці
Config.EVENTS = {
	lightning = "⚡ Lightning: stay out of the red circles",
	wind = "💨 Side wind",
	debris = "☄️ Rocks falling from the sky",
	twister = "🌪️ Little twisters on the road",
	fog = "🌫️ Thick fog",
	golden = "✨ Golden race: cups ×2",
}

-- Звуки з відкритих бібліотек Roblox (APM Music і ProSoundEffects)
Config.SOUNDS = {
	windLoop = 9113286969, -- тихий вітер увесь час
	roarLoop = 9118748093, -- гул торнадо, гучнішає зблизька
	thunder = 9116282875,
	win = 1836473422, -- фанфари на фініші
	musicLobby = 1842976958,
	musicRace = 1847683499,
	gust = 9113080188,
	rock = 9118612665,
	buy = 9113728049,
	chime = 9116395089, -- переродження і щоденна нагорода
	beep = 9117060548, -- відлік перед стартом
	caught = 9114221327,
}

-- Удар об перешкоду на трасі: вона відлітає, а бігун на мить кумедно перекидається
Config.SMASH_REACH = 26 -- за скільки студів від перешкоди сервер ще вірить у зіткнення (без запасу на швидкість бігу)
Config.TUMBLE_TIME = 0.6 -- скільки секунд триває перекид
Config.TUMBLE_SAFE = 1 -- скільки секунд після перекиду наступна перешкода вже не збиває з ніг
-- Легкі речі на дорозі (коробки, кавуни, сніговики): розсипаються від удару, але з ніг не збивають і заряд каменя не забирають
Config.LIGHT_STEP = 80 -- через скільки студів стоять легкі речі: то одна, то дві поруч
-- Камені сили стоять на трасі по три різні в ряд. Крізь який пробіг, той і діє: стільки наступних ударів особливі, без перекиду.
Config.GEM_CHARGES = 3
-- На якій відстані від старту стоять ряди каменів. Перший стоїть до перешкод, другий і третій — посередині між рядами важких перешкод
-- (вони йдуть від 225 що JUMP_BAR_STEP, плюс-мінус 20), щоб ящик не опинився просто перед каменем.
Config.GEM_SPOTS = { 120, 1500, 2850 }
Config.GEMS = {
	{ id = "strength", icon = "💪", color = Color3.fromRGB(255, 59, 48), note = "💎 Gem of Strength! Smash the crates!" },
	{ id = "jelly", icon = "🐸", color = Color3.fromRGB(53, 224, 106), note = "💎 Jelly Gem! Crates become trampolines!" },
	{ id = "ice", icon = "❄️", color = Color3.fromRGB(57, 184, 255), note = "💎 Ice Gem! Crates slide and knock others down!" },
	{ id = "gravity", icon = "🎈", color = Color3.fromRGB(162, 75, 255), note = "💎 Gravity Gem! Crates float away!" },
	{ id = "magic", icon = "🐔", color = Color3.fromRGB(255, 200, 31), note = "💎 Magic Gem! Crates turn into chickens!" },
	{ id = "rainbow", icon = "🌈", color = Color3.fromRGB(255, 122, 196), note = "💎 Rainbow Gem! A surprise every time!" },
}
Config.JELLY_JUMP = 95 -- з якою швидкістю желе підкидає бігуна вгору (приблизно 23 студи)
Config.JELLY_TIME = 0.85 -- скільки секунд бігун крутить сальто в повітрі
Config.ICE_RANGE = 230 -- на скільки студів уперед ковзає крижана брила й збиває все на своєму шляху

-- Тренування в ритм: на біговій доріжці тиснеш у такт і набираєш комбо, яке множить приріст швидкості
Config.BEAT_PERIOD = 1.5 -- секунд між ударами ритму
Config.BEAT_WINDOW = 0.28 -- на скільки секунд можна схибити
Config.COMBO_MAX = 5
Config.COMBO_BONUS = 0.4 -- +40% за кожен рівень комбо, тобто до x3

-- Бонуси на трасі
Config.PICKUP_STEP = 170 -- через скільки студів стоять прискорювачі
Config.BOOST_FACTOR = 1.6 -- у скільки разів прискорювач додає бігу
Config.BOOST_TIME = 2.5 -- на скільки секунд
Config.TRACK_CUPS = 3 -- скільки кубків лежить на трасі за забіг
-- Бонус не кладемо туди, де стоїть важка перешкода: ближче ніж стільки студів убік і вздовж траси.
-- Інакше ящик опиняється просто на прискорювачі, і хто біжить по бонус, той падає.
Config.PICKUP_CLEAR_SIDE = 10
Config.PICKUP_CLEAR_ALONG = 14
Config.PLACE_BONUS = 0.5 -- перше місце отримує на стільки більше кубків (коли біжать хоча б двоє)

-- Ривок від торнадо: раз за забіг, коли торнадо ось-ось наздожене, бігун сам на мить прискорюється
Config.CLOSE_CALL_GAP = 30 -- за скільки студів до торнадо спрацьовує
Config.CLOSE_CALL_FACTOR = 1.25 -- у скільки разів додає бігу (слабше за прискорювач із траси)
Config.CLOSE_CALL_TIME = 2 -- на скільки секунд

-- Боти-бігуни: коли гравців у забігу мало, поруч біжать прості фігурки, щоб було кого обганяти.
-- pace — частка від середньої швидкості бігу гравців цього забігу. Боти не беруть бонусів із траси,
-- тож уважний гравець із прискорювачами обжене навіть найшвидшого.
Config.BOT_FILL_TO = 4 -- до скількох бігунів доповнюємо забіг ботами
Config.BOTS = {
	{ icon = "🦊", pace = 0.94, color = Color3.fromRGB(240, 140, 50), accent = Color3.fromRGB(255, 240, 220) },
	{ icon = "🐸", pace = 0.82, color = Color3.fromRGB(110, 200, 90), accent = Color3.fromRGB(60, 140, 60) },
	{ icon = "🤖", pace = 1.06, color = Color3.fromRGB(150, 170, 200), accent = Color3.fromRGB(70, 80, 100) },
}

-- Статистика новачків: скільки гравців дійшло до кожного кроку. Її видно лише власникові в Creator Hub → Analytics → Funnel.
-- id — наліпка, яку дають за цей крок (join — перший вхід у гру). Кроки мають іти в тому порядку, у якому їх проходять:
-- пропущений крок Roblox вважає пройденим. Купити щось можна й до першої втечі, тому покупка йде окремою лінійкою.
Config.FUNNELS = {
	{ name = "Onboarding", steps = { { "join", "Joined" }, { "train", "Trained" }, { "race", "Raced" }, { "escape", "Escaped" } } },
	{ name = "Shop", steps = { { "join", "Joined" }, { "buy", "Bought" } } },
}

-- Друг на тому самому сервері: кожна втеча дає обом ще стільки кубків. Нагорода за гру разом, а не за запрошення.
Config.FRIEND_CUPS = 1

-- Подарунки за гру: щодня три, кожен за GIFT_MINUTES хвилин. Більше навмисно немає: довго сидіти в грі не треба.
Config.GIFT_MINUTES = 5
Config.GIFTS = { 1, 2, 3 } -- кубків у першому, другому і третьому подарунку дня

-- Щоденні завдання: щодня діють три з цих семи, і щодня трійка інша (див. Config.questsForDay)
Config.QUEST_REWARD = 2 -- кубків за одне завдання
Config.QUEST_ALL_BONUS = 3 -- ще кубків, коли виконано всі три
Config.QUESTS = {
	{ id = "win", text = "Escape the tornado 2 times", goal = 2 },
	{ id = "meters", text = "Run 6000 m in races", goal = 6000 },
	{ id = "train", text = "Train on a treadmill for 60 s", goal = 60 },
	{ id = "pickups", text = "Grab 8 pickups in races", goal = 8 },
	{ id = "combo", text = "Get a x3 combo on a treadmill", goal = 1 },
	{ id = "event", text = "Escape in a race with an event", goal = 1 },
	{ id = "races", text = "Run in 3 races", goal = 3 }, -- рахується й забіг, де торнадо спіймало
}

-- Альбом наліпок: кожну отримують один раз і назавжди. Ідуть рядками по STICKERS_PER_ROW, за повний рядок є кубки.
-- event_* і theme_* — втеча в забігу з такою подією чи на такій трасі. id зберігаються, тому їх не перейменовуємо.
Config.STICKERS_PER_ROW = 4
Config.STICKER_ROW_REWARD = 5 -- кубків за повний рядок
Config.STICKERS = {
	{ id = "train", icon = "👟", text = "Train on a treadmill" },
	{ id = "race", icon = "🏃", text = "Run in a race" },
	{ id = "escape", icon = "🌪️", text = "Escape the tornado" },
	{ id = "buy", icon = "🛒", text = "Buy something in the shop" },
	{ id = "boost", icon = "⚡", text = "Step on a speed boost" },
	{ id = "shield", icon = "🛡️", text = "Pick up a shield" },
	{ id = "block", icon = "💪", text = "Block a hit with a shield" },
	{ id = "trackcup", icon = "🏆", text = "Grab a cup during a race" },
	{ id = "event_lightning", icon = "🌩️", text = "Escape in a lightning storm" },
	{ id = "event_wind", icon = "💨", text = "Escape in a strong wind" },
	{ id = "event_debris", icon = "☄️", text = "Escape from falling rocks" },
	{ id = "event_twister", icon = "🌀", text = "Escape past little twisters" },
	{ id = "theme_meadow", icon = "🌳", text = "Escape in the Meadow" },
	{ id = "theme_desert", icon = "🏜️", text = "Escape in the Desert" },
	{ id = "theme_winter", icon = "❄️", text = "Escape in the Winter" },
	{ id = "theme_city", icon = "🏙️", text = "Escape in the City" },
	{ id = "combo", icon = "🎵", text = "Reach a x3 combo" },
	{ id = "first", icon = "🥇", text = "Finish in 1st place" },
	{ id = "level5", icon = "🔥", text = "Escape a level 5 tornado" },
	{ id = "rebirth", icon = "🔁", text = "Do a rebirth" },
}

-- Швидкість бігу (WalkSpeed) з очок швидкості та бусту від сліду
function Config.walkSpeedFor(speed, boost)
	local ws = Config.BASE_WALKSPEED + Config.WALK_CURVE_MULT * math.max(0, speed) ^ Config.WALK_CURVE_POWER
	return math.min(Config.MAX_WALKSPEED, ws + (boost or 0))
end

-- Яка сила спрацює від каменя. Веселковий бере одну з п'яти за місцем перешкоди: так сервер і клієнт
-- обирають ту саму, не чекаючи одне на одного.
function Config.gemPower(gem, z)
	if gem == "rainbow" then
		return Config.GEMS[math.floor(z) % (#Config.GEMS - 1) + 1].id
	end
	return gem
end

-- Крижана брила завжди ковзає швидше за бігуна
function Config.iceSpeed(walkSpeed)
	return math.max(170, walkSpeed + 70)
end

-- Параметри торнадо для рівня
function Config.tornadoStats(level)
	local maxSpeed = Config.TORNADO_BASE_MAX + Config.TORNADO_MAX_PER_LEVEL * level
	return {
		start = Config.TORNADO_BASE_START + Config.TORNADO_START_PER_LEVEL * level,
		max = maxSpeed,
		accel = maxSpeed / Config.TORNADO_RAMP_TIME,
	}
end

-- Чи пройшов гравець навчання, за його збереженими даними.
-- saved — поле tutorialDone зі збереження: true, false або nil (старе збереження, зроблене до появи навчання).
-- Кубки тут не доказ: щоденна нагорода дає кубок уже в перший візит. Тому, якщо записано false,
-- дитина вийшла, не закінчивши навчання, і бачить його знову.
function Config.tutorialFinished(saved, totalCups, speed, rebirths)
	if saved == true or rebirths > 0 then
		return true
	elseif saved == false then
		return false
	end
	return totalCups > 0 or speed >= Config.TUTORIAL_SKIP_SPEED
end

-- Номери трьох завдань дня в Config.QUESTS. day — номер доби. Щодня починаємо з наступного завдання
-- й беремо через одне. Коли завдань сім, трійка повторюється лише через тиждень; коли їх було шість,
-- чергувались ті самі дві трійки.
function Config.questsForDay(day)
	local picks = {}
	for k = 0, 2 do
		picks[k + 1] = (day + k * 2) % #Config.QUESTS + 1
	end
	return picks
end

-- Скільки очок швидкості треба для наступного переродження
function Config.rebirthNeed(rebirths)
	return Config.REBIRTH_BASE * (rebirths + 1)
end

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

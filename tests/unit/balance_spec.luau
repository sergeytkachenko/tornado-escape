-- Правила балансу. Сюди потрапляє таблиця Config (див. tools/check.py).
-- Це межі, у яких фабрика може міняти числа сама. Вийти за межу можна лише свідомо, разом із цим файлом,
-- а зміна цього файла вважається великою й чекає схвалення власника.
local pass, fail = 0, 0

local function check(name, cond, detail)
	if cond then
		pass += 1
	else
		fail += 1
		print(("FAIL %s | %s"):format(name, tostring(detail or "")))
	end
end

local function between(name, value, lo, hi)
	check(name, type(value) == "number" and value >= lo and value <= hi, ("%s не в межах %s..%s"):format(tostring(value), lo, hi))
end

local function isText(v)
	return type(v) == "string" and #v > 0
end

-- Основні числа ---------------------------------------------------------
between("INTERMISSION", Config.INTERMISSION, 10, 45)
between("ROUND_MAX_TIME", Config.ROUND_MAX_TIME, 60, 300)
between("TRACK_LENGTH", Config.TRACK_LENGTH, 2000, 6000)
between("TRACK_WIDTH", Config.TRACK_WIDTH, 60, 140)
between("JUMP_BAR_STEP", Config.JUMP_BAR_STEP, 80, 400)
between("TRAMPOLINE_JUMP", Config.TRAMPOLINE_JUMP, 55, 120)
check("BASE_WALKSPEED", Config.BASE_WALKSPEED == 16, "звичайна швидкість Roblox має лишатись 16")
between("MAX_WALKSPEED", Config.MAX_WALKSPEED, 200, 400)
between("STUN_FACTOR", Config.STUN_FACTOR, 0.2, 0.8)
between("RUN_TICK", Config.RUN_TICK, 0.25, 1)
between("RUN_GAIN", Config.RUN_GAIN, 1, 5)
between("TREADMILL_GAIN", Config.TREADMILL_GAIN, 10, 60)
between("TREADMILL_COUNT", Config.TREADMILL_COUNT, 6, 24)
between("CUP_MULT_BONUS", Config.CUP_MULT_BONUS, 0.02, 0.25)
between("CUPS_PER_LEVEL", Config.CUPS_PER_LEVEL, 1, 3)
between("DISTANCE_PER_BONUS", Config.DISTANCE_PER_BONUS, 5, 100)
between("FINISH_BONUS", Config.FINISH_BONUS, 20, 400)
between("REBIRTH_BASE", Config.REBIRTH_BASE, 20000, 1000000)
between("REBIRTH_BONUS", Config.REBIRTH_BONUS, 0.25, 2)
between("DAILY_CUPS_PER_DAY", Config.DAILY_CUPS_PER_DAY, 1, 3)
between("DAILY_SPEED_PER_DAY", Config.DAILY_SPEED_PER_DAY, 50, 2000)
between("DAILY_MAX_STREAK", Config.DAILY_MAX_STREAK, 3, 14)
between("AUTOSAVE_INTERVAL", Config.AUTOSAVE_INTERVAL, 30, 180)
check("DATASTORE_NAME", Config.DATASTORE_NAME == "TornadoEscape_v1", "назву сховища міняти не можна")

-- Швидкість бігу --------------------------------------------------------
check("walkSpeedFor(0) це звичайна швидкість", Config.walkSpeedFor(0, 0) == Config.BASE_WALKSPEED)
do
	local prev, mono = -1, true
	for _, points in { 0, 1, 10, 100, 1000, 10000, 100000, 1000000, 100000000 } do
		local ws = Config.walkSpeedFor(points, 0)
		if ws < prev or ws > Config.MAX_WALKSPEED then
			mono = false
		end
		prev = ws
	end
	check("швидкість бігу росте й не перевищує межу", mono)
	check("буст сліду додається", Config.walkSpeedFor(100, 5) > Config.walkSpeedFor(100, 0))
	check("від'ємні очки не ламають формулу", Config.walkSpeedFor(-50, 0) == Config.BASE_WALKSPEED)
end

-- Торнадо ---------------------------------------------------------------
do
	local growing = true
	for level = 1, 30 do
		local a, b = Config.tornadoStats(level), Config.tornadoStats(level + 1)
		if not (b.max > a.max and b.start >= a.start and a.start < a.max and a.accel > 0) then
			growing = false
		end
	end
	check("торнадо з кожним рівнем швидше", growing)
	between("TORNADO_START_GAP", Config.TORNADO_START_GAP, 60, 300)
	between("TORNADO_RAMP_TIME", Config.TORNADO_RAMP_TIME, 4, 30)
end

-- Чи може новачок утекти від торнадо першого рівня після короткого тренування?
-- Рахуємо, за скільки секунд торнадо дійде до фінішу, і скільки секунд на звичайній доріжці
-- (без комбо, кубків і улюбленців) треба, щоб бігти не повільніше.
do
	local stats = Config.tornadoStats(1)
	local distance = Config.TORNADO_START_GAP + Config.TRACK_LENGTH - Config.TORNADO_RADIUS
	local t, pos, v, dt = 0, 0, stats.start, 0.05
	while pos < distance and t < 1000 do
		v = math.min(stats.max, v + stats.accel * dt)
		pos += v * dt
		t += dt
	end
	local neededWalk = Config.TRACK_LENGTH / t
	local points = 0
	while Config.walkSpeedFor(points, 0) < neededWalk and points < 10000000 do
		points += 10
	end
	local trainSeconds = points / (Config.TREADMILL_GAIN / Config.RUN_TICK)
	check(
		"новачок може втекти від торнадо 1 рівня після 2 хвилин тренування",
		trainSeconds <= 120,
		("треба %.0f с тренування (швидкість бігу %.1f, очок %.0f)"):format(trainSeconds, neededWalk, points)
	)
	check(
		"перше торнадо не можна обігнати зовсім без тренування",
		Config.walkSpeedFor(0, 0) < neededWalk,
		"інакше тренування не має сенсу"
	)
	check("забіг вміщається в ROUND_MAX_TIME", t < Config.ROUND_MAX_TIME, ("торнадо йде до фінішу %.0f с"):format(t))
end

-- Навчання новачка -------------------------------------------------------
between("TUTORIAL_SKIP_SPEED", Config.TUTORIAL_SKIP_SPEED, 100, 100000)
do
	local done = Config.tutorialFinished
	check("навчання: пройдене не показуємо", done(true, 0, 0, 0) == true)
	check("навчання: не закінчив і має кубок від щоденної нагороди, показуємо знову", done(false, 1, 300, 0) == false)
	check("навчання: не закінчив і заходив багато днів, показуємо знову", done(false, 15, 4500, 0) == false)
	check("навчання: після переродження не показуємо", done(false, 0, 0, 1) == true)
	check("навчання: старе збереження з кубками не показуємо", done(nil, 3, 0, 0) == true)
	check("навчання: старе збереження зі швидкістю не показуємо", done(nil, 0, Config.TUTORIAL_SKIP_SPEED, 0) == true)
	check("навчання: старе порожнє збереження показуємо", done(nil, 0, 0, 0) == false)
end

-- Переродження -----------------------------------------------------------
check("кожне переродження дорожче", Config.rebirthNeed(1) > Config.rebirthNeed(0) and Config.rebirthNeed(5) > Config.rebirthNeed(4))

-- Магазин ----------------------------------------------------------------
local function checkShop(label, list, valueField, minValue, maxPrice)
	check(label .. ": є товари", type(list) == "table" and #list >= 1)
	local seen, ordered = {}, true
	for i, item in list do
		check(("%s[%d] id"):format(label, i), isText(item.id) and not seen[item.id], "порожній або повторний id")
		seen[item.id] = true
		check(("%s[%d] назва"):format(label, i), isText(item.name) and utf8.len(item.name) <= 24, "назва порожня або довша за 24 знаки")
		check(("%s[%d] ціна"):format(label, i), type(item.price) == "number" and item.price >= 1 and item.price <= maxPrice and item.price % 1 == 0)
		check(("%s[%d] %s"):format(label, i, valueField), type(item[valueField]) == "number" and item[valueField] > minValue)
		local prev = list[i - 1]
		if prev and not (item.price > prev.price and item[valueField] > prev[valueField]) then
			ordered = false
		end
	end
	check(label .. ": дорожче означає краще", ordered)
end

checkShop("TRAILS", Config.TRAILS, "boost", 0, 500)
checkShop("PETS", Config.PETS, "mult", 1, 2000)
checkShop("WORLDS", Config.WORLDS, "mult", 1, 2000)
check("перший слід може купити той, хто втік один раз", Config.TRAILS[1].price <= Config.CUPS_PER_LEVEL)
for i, trail in Config.TRAILS do
	check(("TRAILS[%d] кольори"):format(i), type(trail.colors) == "table" and #trail.colors >= 1)
	check(("TRAILS[%d] буст не ламає межу швидкості"):format(i), trail.boost <= 60)
end
for i, pet in Config.PETS do
	check(("PETS[%d] множник у межах"):format(i), pet.mult <= 20)
	check(("PETS[%d] вигляд"):format(i), isText(pet.kind) and pet.color ~= nil and pet.accent ~= nil)
end
for i, world in Config.WORLDS do
	check(("WORLDS[%d] значок і множник"):format(i), isText(world.icon) and world.mult <= 50)
end

-- Події й звуки ----------------------------------------------------------
do
	local count = 0
	for id, text in Config.EVENTS do
		count += 1
		check("EVENTS." .. tostring(id), isText(id) and isText(text) and utf8.len(text) <= 48, "назва події порожня або довша за 48 знаків")
	end
	check("подій не менше чотирьох", count >= 4)
	for name, id in Config.SOUNDS do
		check("SOUNDS." .. tostring(name), type(id) == "number" and id > 0 and id % 1 == 0)
	end
end

-- Ритм і бонуси на трасі -------------------------------------------------
between("BEAT_PERIOD", Config.BEAT_PERIOD, 0.8, 3)
check("у такт можна влучити", Config.BEAT_WINDOW >= 0.15 and Config.BEAT_WINDOW < Config.BEAT_PERIOD / 2)
between("COMBO_MAX", Config.COMBO_MAX, 3, 10)
between("найбільший множник комбо", 1 + Config.COMBO_BONUS * Config.COMBO_MAX, 1.5, 4)
between("PICKUP_STEP", Config.PICKUP_STEP, 80, 500)
between("BOOST_FACTOR", Config.BOOST_FACTOR, 1.1, 2.2)
between("BOOST_TIME", Config.BOOST_TIME, 1, 6)
between("TRACK_CUPS", Config.TRACK_CUPS, 0, 6)
between("PLACE_BONUS", Config.PLACE_BONUS, 0, 1)
between("FRIEND_CUPS", Config.FRIEND_CUPS, 0, 3)

-- Боти-бігуни ------------------------------------------------------------
between("BOT_FILL_TO", Config.BOT_FILL_TO, 0, 6)
check("ботів не більше трьох (стільки смуг для них на трасі)", type(Config.BOTS) == "table" and #Config.BOTS >= 1 and #Config.BOTS <= 3)
do
	local slower, faster = false, false
	for i, bot in Config.BOTS do
		check(("BOTS[%d] значок і кольори"):format(i), isText(bot.icon) and bot.color ~= nil and bot.accent ~= nil)
		between(("BOTS[%d] pace"):format(i), bot.pace, 0.5, 1.15)
		slower = slower or bot.pace < 1
		faster = faster or bot.pace >= 1
	end
	check("є бот, повільніший за гравця: новачкові є кого обігнати", slower)
	check("є бот, не повільніший за гравця: є за ким гнатися", faster)
end

-- Завдання дня -----------------------------------------------------------
between("QUEST_REWARD", Config.QUEST_REWARD, 1, 5)
between("QUEST_ALL_BONUS", Config.QUEST_ALL_BONUS, 0, 10)
check("завдань не менше трьох: щодня діють три", #Config.QUESTS >= 3)
do
	-- Вибір завдань дня (Config.questsForDay) повторюється через #QUESTS днів, тож досить перевірити стільки діб
	local count = #Config.QUESTS
	local used, usedCount = {}, 0
	local proper, changing = true, true
	local function sameTrio(a, b)
		local inA = {}
		for _, index in a do
			inA[index] = true
		end
		for _, index in b do
			if not inA[index] then
				return false
			end
		end
		return true
	end
	for day = 0, count - 1 do
		local picks = Config.questsForDay(day)
		if #picks ~= 3 or picks[1] == picks[2] or picks[1] == picks[3] or picks[2] == picks[3] then
			proper = false
		end
		for _, index in picks do
			if Config.QUESTS[index] == nil then
				proper = false
			elseif not used[index] then
				used[index] = true
				usedCount += 1
			end
		end
		-- Учорашня й позавчорашня трійки мають бути інші: шість завдань давали ті самі дві трійки через день
		if sameTrio(picks, Config.questsForDay(day + 1)) or sameTrio(picks, Config.questsForDay(day + 2)) then
			changing = false
		end
	end
	check("завдання дня: щодня три різні завдання зі списку", proper)
	check("завдання дня: кожне завдання колись трапляється", usedCount == count, ("%d із %d"):format(usedCount, count))
	check("завдання дня: трійка не повторюється ні завтра, ні післязавтра", changing)
end
do
	local seen = {}
	for i, quest in Config.QUESTS do
		check(("QUESTS[%d] id"):format(i), isText(quest.id) and not seen[quest.id])
		seen[quest.id] = true
		check(("QUESTS[%d] текст"):format(i), isText(quest.text) and utf8.len(quest.text) <= 40, "текст порожній або довший за 40 знаків")
		check(("QUESTS[%d] мета"):format(i), type(quest.goal) == "number" and quest.goal >= 1)
	end
end

-- Трофеї: лише для слави, тому дорожчі за все корисне в магазині ----------
do
	local dearest = 0
	for _, list in { Config.TRAILS, Config.PETS, Config.WORLDS } do
		for _, item in list do
			dearest = math.max(dearest, item.price)
		end
	end
	local seen, prev = {}, dearest
	for i, trophy in Config.TROPHIES do
		check(("TROPHIES[%d] id, назва, значок"):format(i), isText(trophy.id) and not seen[trophy.id] and isText(trophy.name) and utf8.len(trophy.name) <= 24 and isText(trophy.icon))
		seen[trophy.id] = true
		check(("TROPHIES[%d] ціна"):format(i), trophy.price > prev and trophy.price <= 2000 and trophy.price % 1 == 0, trophy.price)
		prev = trophy.price
		check(("TROPHIES[%d] не дає переваги"):format(i), trophy.boost == nil and trophy.mult == nil)
	end
end

-- Подарунки за гру: небагато, щоб дитина не сиділа в грі заради них ---------
between("GIFT_MINUTES", Config.GIFT_MINUTES, 3, 15)
check("усі подарунки дня займають не більше пів години", #Config.GIFTS >= 1 and #Config.GIFTS * Config.GIFT_MINUTES <= 30)
do
	local sum = 0
	for i, cups in Config.GIFTS do
		check(("GIFTS[%d] кубки"):format(i), cups % 1 == 0 and cups >= (Config.GIFTS[i - 1] or 1))
		sum += cups
	end
	between("кубків у подарунках за день", sum, 1, 10)
end

-- Капелюхи --------------------------------------------------------------
do
	local seen, prev = {}, 1
	for i, hat in Config.HATS do
		check(("HATS[%d] id, назва, значок"):format(i), isText(hat.id) and not seen[hat.id] and isText(hat.name) and utf8.len(hat.name) <= 24 and isText(hat.icon))
		seen[hat.id] = true
		check(("HATS[%d] рівні йдуть угору"):format(i), hat.level > prev and hat.level <= 30, hat.level)
		prev = hat.level
		check(("HATS[%d] місце"):format(i), hat.slot == "face" or hat.slot == "head", hat.slot)
		check(("HATS[%d] не дає переваги"):format(i), hat.boost == nil and hat.mult == nil)
	end
end

-- Статистика новачків ---------------------------------------------------
do
	local known = { join = true }
	for _, sticker in Config.STICKERS do
		known[sticker.id] = true
	end
	check("лінійок статистики не більше десяти (межа Roblox)", #Config.FUNNELS >= 1 and #Config.FUNNELS <= 10)
	for _, funnel in Config.FUNNELS do
		check("статистика " .. funnel.name .. ": починається з входу", funnel.steps[1][1] == "join" and #funnel.steps >= 2)
		for i, step in funnel.steps do
			check(("статистика %s, крок %d: така наліпка є"):format(funnel.name, i), known[step[1]] == true and isText(step[2]), step[1])
		end
	end
end

-- Альбом наліпок --------------------------------------------------------
between("STICKER_ROW_REWARD", Config.STICKER_ROW_REWARD, 1, 10)
check("наліпок рівно на повні рядки", #Config.STICKERS > 0 and #Config.STICKERS % Config.STICKERS_PER_ROW == 0, #Config.STICKERS)
do
	local seen = {}
	for i, sticker in Config.STICKERS do
		check(("STICKERS[%d] id"):format(i), isText(sticker.id) and not seen[sticker.id] and not string.find(sticker.id, ",", 1, true))
		seen[sticker.id] = true
		check(("STICKERS[%d] значок і текст"):format(i), isText(sticker.icon) and isText(sticker.text) and utf8.len(sticker.text) <= 40)
		local event = string.match(sticker.id, "^event_(.+)$")
		check(("STICKERS[%d] подія існує"):format(i), event == nil or Config.EVENTS[event] ~= nil, event)
	end
	for _, world in Config.WORLDS do
		check("є наліпка за світ " .. world.id, seen["theme_" .. world.id] == true)
	end
end

print(("DONE pass=%d fail=%d"):format(pass, fail))
if fail > 0 then
	error("правила балансу порушено")
end

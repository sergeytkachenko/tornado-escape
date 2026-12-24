local LocalizationService = game:GetService("LocalizationService")

local Language = {}

Language.UKRAINIAN = {
	{ "White trail", "Білий слід" },
	{ "Fire trail", "Вогняний слід" },
	{ "Ice trail", "Крижаний слід" },
	{ "Toxic trail", "Токсичний слід" },
	{ "Rainbow trail", "Веселковий слід" },
	{ "Gold trail", "Золотий слід" },
	{ "Star trail", "Зоряний слід" },
	{ "Puppy", "Песик" },
	{ "Kitty", "Котик" },
	{ "Bunny", "Зайчик" },
	{ "Husky", "Хаскі" },
	{ "Baby dragon", "Дракончик" },
	{ "Ice dragon", "Крижаний дракон" },
	{ "Unicorn", "Єдиноріг" },
	{ "Meadow", "Луг" },
	{ "Desert", "Пустеля" },
	{ "Winter", "Зима" },
	{ "City", "Місто" },
	{ "⚡ Lightning: stay out of the red circles", "⚡ Гроза: тікай від червоних кіл" },
	{ "💨 Side wind", "💨 Боковий вітер" },
	{ "☄️ Rocks falling from the sky", "☄️ З неба падає каміння" },
	{ "🌪️ Little twisters on the road", "🌪️ Малі смерчі на трасі" },
	{ "🌫️ Thick fog", "🌫️ Густий туман" },
	{ "✨ Golden race: cups ×2", "✨ Золотий забіг: кубки ×2" },
	{ "Escape the tornado 2 times", "Втечи від торнадо 2 рази" },
	{ "Run 6000 m in races", "Пробіжи в забігах 6000 м" },
	{ "Train on a treadmill for 60 s", "Потренуйся на доріжці 60 с" },
	{ "Grab 8 pickups in races", "Збери 8 бонусів на трасі" },
	{ "Get a x3 combo on a treadmill", "Набери комбо x3 на доріжці" },
	{ "Escape in a race with an event", "Втечи в забігу з подією" },
	{ "Speed", "Швидкість" },
	{ "Cups", "Кубки" },
	{ "Loading...", "Завантаження..." },
	{ "🏃 Race in {1} s · Tornado level: {2} · on a treadmill you skip the race", "🏃 Забіг через {1} с · Рівень торнадо: {2} · на доріжці забіг пропускаєш" },
	{ "Level {1} · Get ready... {2}", "Рівень {1} · Приготуйся... {2}" },
	{ "🌪️ RUN! Tornado speed: {1} · Running: {2}", "🌪️ ТІКАЙ! Швидкість торнадо: {1} · Біжать: {2}" },
	{ "{1} of {2} escaped! The tornado gets stronger...", "Втекли {1} з {2}! Торнадо стає сильнішим..." },
	{ "{1} of {2} escaped. The tornado level stays the same", "Втекли {1} з {2}. Рівень торнадо той самий" },
	{ "The tornado caught everyone! Train more 💪", "Торнадо переміг усіх! Тренуйся більше 💪" },
	{ "{1} {2:translate} track", "{1} Траса: {2:translate}" },
	{ "{1} {2:translate} track  ·  {3:translate}", "{1} Траса: {2:translate}  ·  {3:translate}" },
	{ "🌪️ RUN FROM THE TORNADO\nStand on a treadmill to get faster!", "🌪️ ТІКАЙ ВІД ТОРНАДО\nСтань на бігову доріжку, щоб стати швидшим!" },
	{ "🏁 FINISH", "🏁 ФІНІШ" },
	{ "🏁 RACE TRACK\nThe race starts by itself", "🏁 ТРАСА\nЗабіг почнеться сам" },
	{ "🤸 Jump!", "🤸 Стрибай!" },
	{ "👀 Lookout: watch the race", "👀 Вежа: дивись на забіг" },
	{ "Open the shop", "Відкрити магазин" },
	{ "🏆 Escape the tornado to win cups", "🏆 Кубки за втечу від торнадо" },
	{ "🏃 STAND\n+⚡", "🏃 СТАНЬ\n+⚡" },
	{ "{1} {2:translate}\nspeed ×{3} · {4} 🏆 in the shop", "{1} {2:translate}\nшвидкість ×{3} · {4} 🏆 у магазині" },
	{ "🔒 {1:translate} world: buy it in the shop for {2} 🏆", "🔒 Світ «{1:translate}»: купи в магазині за {2} 🏆" },
	{ "🏆 TOP PLAYERS", "🏆 НАЙКРАЩІ ГРАВЦІ" },
	{ "🏆 TOP ON THIS SERVER", "🏆 НАЙКРАЩІ НА СЕРВЕРІ" },
	{ "👑 ADMIN", "👑 АДМІН" },
	{ "🛡️ Your shield saved you!", "🛡️ Щит врятував від удару!" },
	{ "⚡ Lightning! You are slowed down", "⚡ Блискавка! Ти сповільнений" },
	{ "☄️ A rock hit you!", "☄️ Тебе зачепило каменем!" },
	{ "🌪️ A little twister spun you around!", "🌪️ Малий смерч закрутив тебе!" },
	{ "🏆 +1 cup on the track!", "🏆 +1 кубок на трасі!" },
	{ "💨 The tornado is close! Speed burst!", "💨 Торнадо зовсім близько! Ривок!" },
	{ "The tornado caught you! +{1} ⚡ for {2} m", "Торнадо наздогнав! +{1} ⚡ за {2} м" },
	{ "🥇 1st place!", "🥇 1 місце!" },
	{ "🥈 2nd place!", "🥈 2 місце!" },
	{ "🥉 3rd place!", "🥉 3 місце!" },
	{ "🏆 You escaped the tornado! +{1} 🏆, +{2} ⚡", "🏆 Ти втік від торнадо! +{1} 🏆, +{2} ⚡" },
	{ "{1:translate} 🏆 You escaped the tornado! +{2} 🏆, +{3} ⚡", "{1:translate} 🏆 Ти втік від торнадо! +{2} 🏆, +{3} ⚡" },
	{ "📋 Quest done: {1:translate}! +{2} 🏆", "📋 Завдання виконано: {1:translate}! +{2} 🏆" },
	{ "🎉 All of today's quests are done! +{1} 🏆", "🎉 Усі завдання на сьогодні виконано! +{1} 🏆" },
	{ "🎁 Daily reward, day {1}: +{2} 🏆, +{3} ⚡", "🎁 Щоденна нагорода, день {1}: +{2} 🏆, +{3} ⚡" },
	{ "⚠️ Saving is not working right now: this visit's progress will not be saved", "⚠️ Збереження зараз недоступне: прогрес цього разу не збережеться" },
	{ "No such item", "Немає такого товару" },
	{ "Already bought", "Уже куплено" },
	{ "Not enough cups: you need {1} 🏆", "Не вистачає кубків: треба {1} 🏆" },
	{ "Bought: {1:translate}", "Куплено: {1:translate}" },
	{ "You bought the {1:translate} world! Its treadmills are in the lobby", "Куплено світ «{1:translate}»! Його бігові доріжки стоять у лобі" },
	{ "Still loading your data", "Дані ще завантажуються" },
	{ "Buy this trail first", "Спочатку купи цей слід" },
	{ "Wearing: {1:translate}", "Одягнено: {1:translate}" },
	{ "Trail taken off", "Слід знято" },
	{ "Buy this pet first", "Спочатку купи цього улюбленця" },
	{ "Running with you: {1:translate}", "З тобою біжить: {1:translate}" },
	{ "Your pet is resting", "Улюбленець відпочиває" },
	{ "You need {1} ⚡ speed", "Потрібно {1} ⚡ швидкості" },
	{ "Rebirth {1}! Your speed grows even faster", "Переродження {1}! Швидкість росте ще швидше" },
	{ "🌪️ behind: {1} m  ·  🏁 to finish: {2} m", "🌪️ позаду: {1} м  ·  🏁 до фінішу: {2} м" },
	{ "⬇ STAND HERE ⬇", "⬇ СТАНЬ СЮДИ ⬇" },
	{ "🏃 Run forward and escape the tornado! Space jumps over barriers", "🏃 Біжи вперед і тікай від торнадо! Пробіл — стрибок через перешкоди" },
	{ "🏃 Run forward and escape the tornado! Jump over barriers", "🏃 Біжи вперед і тікай від торнадо! Перестрибуй перешкоди" },
	{ "🛒 Spend cups 🏆 on trails and pets in the shop! Train more to run faster", "🛒 За кубки 🏆 купуй сліди й улюбленців у магазині! Більше тренуйся — швидше бігатимеш" },
	{ "👟 Run to a treadmill and stand on it!", "👟 Біжи до бігової доріжки і стань на неї!" },
	{ "⚡ Well done! Stay here: your speed grows by itself", "⚡ Молодець! Стій тут — швидкість росте сама" },
	{ "🌪️ Now you are faster! Step off and wait for the race", "🌪️ Тепер ти швидший! Зійди з доріжки й чекай забігу" },
	{ "🌪️ Wait for the race. When it starts, run from the tornado to the finish 🏁", "🌪️ Чекай забігу. Коли почнеться — тікай від торнадо до фінішу 🏁" },
	{ "RUN!", "ТІКАЙ!" },
	{ "🔒 Shift Lock: ON", "🔒 Shift Lock: увімкнено" },
	{ "🔓 Shift Lock: OFF", "🔓 Shift Lock: вимкнено" },
	{ "Press E in the green zone", "Тисни E в зеленій зоні" },
	{ "Press the button in the green zone", "Тисни кнопку в зеленій зоні" },
	{ "PRESS!", "ТИСНИ!" },
	{ "Combo x{1}", "Комбо x{1}" },
	{ "📋 Quests", "📋 Завдання" },
	{ "📋 Quests {1}/{2}", "📋 Завдання {1}/{2}" },
	{ "Today's quests · {1} 🏆 for each", "Завдання на сьогодні · нагорода {1} 🏆 за кожне" },
	{ "✅ {1:translate}  ·  {2}/{3}", "✅ {1:translate}  ·  {2}/{3}" },
	{ "▫️ {1:translate}  ·  {2}/{3}", "▫️ {1:translate}  ·  {2}/{3}" },
	{ "🛒 Shop", "🛒 Магазин" },
	{ "Escape the tornado to earn cups", "Кубки дають за втечу від торнадо" },
	{ "Trails", "Сліди" },
	{ "Pets", "Улюбленці" },
	{ "Worlds", "Світи" },
	{ "🔁 Rebirth", "🔁 Переродж." },
	{ "The shop is not available, try again", "Магазин зараз недоступний, спробуй ще раз" },
	{ "Take off", "Зняти" },
	{ "Buy {1} 🏆", "Купити {1} 🏆" },
	{ "⚡ +{1} running speed", "⚡ +{1} до швидкості бігу" },
	{ "Wear", "Одягнути" },
	{ "⚡ speed grows {1} times faster", "⚡ швидкість росте ×{1} швидше" },
	{ "Take along", "Взяти з собою" },
	{ "Treadmills ×{1} in the lobby and a track in this style", "Бігові доріжки ×{1} у лобі та траса в цьому стилі" },
	{ "Unlocked ✓", "Відкрито ✓" },
	{ "🔁 Rebirths: {1}", "🔁 Переродження: {1}" },
	{ "Your speed drops to zero, but from then on it grows 100% faster, forever. Cups, trails, pets and worlds stay.", "Швидкість скидається до нуля, зате надалі росте ще на 100% швидше, і це назавжди. Кубки, сліди, улюбленці та світи залишаються." },
	{ "Rebirth", "Переродитися" },
	{ "You need {1} ⚡ speed, you have {2}. Rebirth multiplier now: x{3}", "Потрібно {1} ⚡ швидкості, у тебе {2}. Зараз множник від перероджень: x{3}" },
}

local attempted = false

function Language.install()
	if attempted or LocalizationService:FindFirstChild("Ukrainian") then
		return
	end
	attempted = true
	local installed, problem = pcall(function()
		local entries = {}
		for _, pair in Language.UKRAINIAN do
			table.insert(entries, { Key = "", Source = pair[1], Context = "", Example = "", Values = { uk = pair[2] } })
		end
		local translations = Instance.new("LocalizationTable")
		translations.Name = "Ukrainian"
		translations.SourceLocaleId = "en-us"
		translations:SetEntries(entries)
		translations.Parent = LocalizationService
	end)
	if not installed then
		warn("[Language] Ukrainian translations are off, the game stays in English:", problem)
	end
end

return Language

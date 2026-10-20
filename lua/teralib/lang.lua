
local DEFAULT_LANG = 'en'

TeraLib.lang = {}
TeraLib.lang.cache = {} -- Client-side cache to protect the HUD

local langVar = CLIENT and GetConVar( 'gmod_language' ) or nil

local function getCurLang()

	if SERVER or not langVar then return DEFAULT_LANG end
	return langVar:GetString()

end

function TeraLib.lang.GetPhrase( phrase, lang )

	if not isstring( phrase ) then return phrase end

	if SERVER and isentity( lang ) and lang:IsPlayer() then
		lang = lang:GetInfo( 'gmod_language' )
	end

	local targetLang = isstring( lang ) and lang or TeraLib.lang.cur or DEFAULT_LANG
	-- Cache stores phrases of the current language only
	local useCache = CLIENT and targetLang == TeraLib.lang.cur

	if useCache and TeraLib.lang.cache[ phrase ] then
		return TeraLib.lang.cache[ phrase ]
	end

	local langTable = TeraLib.lang[ targetLang ]
	local result = ( langTable and langTable[ phrase ] ) or TeraLib.lang.en[ phrase ] or ( CLIENT and language.GetPhrase( phrase ) ) or phrase

	if useCache then
		TeraLib.lang.cache[ phrase ] = result
	end

	return result

end

function TeraLib.lang.Add( lang, keyPhrase, phrase )

	TeraLib.lang[ lang ] = TeraLib.lang[ lang ] or {}

	TeraLib.lang[ lang ][ keyPhrase ] = phrase
	if CLIENT then TeraLib.lang.cache = {} end

end

--[[
	Resolve a localizable text.
	@param text string|table - phrase key or raw string, or { template, args... } where the template
		is a phrase key or raw string with {1}, {2}... (positional args) and {name} (named args).
		String args are inserted as is, table args are resolved recursively, the rest goes through tostring.
		A placeholder without a matching arg is left as is.
	@param lang string|Player - optional language, see GetPhrase
	@return string
]]--
function TeraLib.lang.Format( text, lang )

	if not istable( text ) then return TeraLib.lang.GetPhrase( text, lang ) end

	local template = TeraLib.lang.GetPhrase( text[ 1 ], lang )

	-- Parentheses drop the replacement count returned by gsub
	return ( template:gsub( '{(%w+)}', function( key )

		local index = tonumber( key )
		-- text[ 1 ] is the template, so {1} is text[ 2 ]
		local value = text[ index and index + 1 or key ]

		if value == nil then return end
		if isstring( value ) then return value end
		if istable( value ) then return TeraLib.lang.Format( value, lang ) end
		return tostring( value )

	end ) )

end

TeraLib.lang.cur = getCurLang()

cvars.AddChangeCallback( 'gmod_language', function( _, _, newVal )

	TeraLib.lang.cur = newVal
	TeraLib.lang.cache = {}
	hook.Run( 'TeraLib.vgui.Reload' )

end, 'TeraLib.lang.UpdateLanguage' )

TeraLib.lang.en = {
	[ 'TeraLib.poweredby' ] = 'Powered by TeraLib',
	[ 'TeraLib.download' ] = 'Create your own addon with TeraLib!',
	[ 'TeraLib.ClickToOpen' ] = '<< Press one of the buttons on the left to select a page',
	[ 'TeraLib.Settings' ] = 'TeraLib control',
	[ 'TeraLib.vgui' ] = 'Appearance',
	[ 'TeraLib.Color.Background' ] = 'Background',
	[ 'TeraLib.Color.Surface' ] = 'Surface',
	[ 'TeraLib.Color.SurfaceAlt' ] = 'Alternate surface',
	[ 'TeraLib.Color.Button' ] = 'Button',
	[ 'TeraLib.Color.ButtonHover' ] = 'Button hover',
	[ 'TeraLib.Color.Accent' ] = 'Accent (button animation)',
	[ 'TeraLib.Color.Active' ] = 'Active element',
	[ 'TeraLib.Color.ScrollTrack' ] = 'Scrollbar track',
	[ 'TeraLib.Color.ScrollGrip' ] = 'Scrollbar grip',
	[ 'TeraLib.Color.SwitchOn' ] = 'Switch on',
	[ 'TeraLib.Color.SwitchOff' ] = 'Switch off',
	[ 'TeraLib.SaveColors' ] = 'Apply visual scheme',
	[ 'TeraLib.LoadPreset' ] = 'Load theme',
	[ 'TeraLib.LoadPresetAndReset' ] = 'Apply theme',
	[ 'TeraLib.SavePreset' ] = 'Save theme',
	[ 'TeraLib.RemovePreset' ] = 'Remove theme',
	[ 'TeraLib.Theme.BuiltInName' ] = 'There is already a built-in theme named "{1}"',
	[ 'TeraLib.Theme.BuiltInReadOnly' ] = 'Built-in themes cannot be changed or removed, create a new theme instead',
	[ 'TeraLib.Preview' ] = 'Preview',
	[ 'TeraLib.FillBlocks' ] = 'Block fill',
	[ 'TeraLib.ButtonsOutlined' ] = 'Outlined buttons',
	[ 'TeraLib.NotifyLayout.Bottom' ] = 'Bottom, Steam-like',
	[ 'TeraLib.NotifyLayout.Side' ] = 'Side',
	[ 'TeraLib.NotifyLayout.Center' ] = 'Side, centered',
	[ 'TeraLib.Section.Colors' ] = 'Main colors',
	[ 'TeraLib.Color.NotifyError' ] = 'Error',
	[ 'TeraLib.Color.NotifyHint' ] = 'Hint',
	[ 'TeraLib.Color.NotifyUndo' ] = 'Undo',
	[ 'TeraLib.Color.NotifyCleanup' ] = 'Cleanup',
	[ 'TeraLib.Section.Buttons' ] = 'Buttons',
	[ 'TeraLib.Section.Notifications' ] = 'Notifications',
	[ 'TeraLib.NewPreset' ] = 'New theme',
	[ 'TeraLib.InsertName' ] = 'Insert name',
	[ 'TeraLib.Create' ] = 'Create',
	[ 'TeraLib.About' ] = 'About TeraLib',
	[ 'TeraLib.Explanation' ] = [[TeraLib is a Garry's Mod library that bundles unified subsystems for addon development: a shared set of themeable VGUI components, localisation, a database wrapper over SQLite/MySQL, and a logger.
	For players this means a consistent, customisable look across every addon built on TeraLib - without replacing the stock Garry's Mod UI.
	If you're a developer who'd like to use TeraLib in your own projects, the panel below links to the addon's Workshop page, where developer-oriented materials are collected.]],
	[ 'TeraLib.TestDrawText' ] = 'This text should demonstrate how TeraLib handles text and wraps it across lines automatically. Everything you see now is a single string passed as an argument to the drawing function and processed automatically, nobody placed the line breaks by hand',
	[ 'TeraLib.Warn.DuplicateSheet' ] = 'PropertySheetVertical: duplicate sheet name "%s", OpenPage by name now opens sheet #%d, sheet #%d is reachable by index only',
	[ 'reset' ] = 'Reset',
	[ 'noname' ] = 'No Name',
	[ 'nothing' ] = 'Nothing here but crickets... For now'
}

TeraLib.lang.ru = {
	[ 'TeraLib.poweredby' ] = 'Создано с помощью TeraLib',
	[ 'TeraLib.download' ] = 'Создать свой аддон с TeraLib!',
	[ 'TeraLib.ClickToOpen' ] = '<< Нажмите на одну из клавиш слева для выбора страницы',
	[ 'TeraLib.Settings' ] = 'Управление TeraLib',
	[ 'TeraLib.vgui' ] = 'Внешний вид',
	[ 'TeraLib.Color.Background' ] = 'Фон',
	[ 'TeraLib.Color.Surface' ] = 'Поверхность',
	[ 'TeraLib.Color.SurfaceAlt' ] = 'Альтернативная поверхность',
	[ 'TeraLib.Color.Button' ] = 'Кнопка',
	[ 'TeraLib.Color.ButtonHover' ] = 'Кнопка при наведении',
	[ 'TeraLib.Color.Accent' ] = 'Акцент (анимация кнопок)',
	[ 'TeraLib.Color.Active' ] = 'Активный элемент',
	[ 'TeraLib.Color.ScrollTrack' ] = 'Дорожка прокрутки',
	[ 'TeraLib.Color.ScrollGrip' ] = 'Ползунок прокрутки',
	[ 'TeraLib.Color.SwitchOn' ] = 'Переключатель включён',
	[ 'TeraLib.Color.SwitchOff' ] = 'Переключатель выключен',
	[ 'TeraLib.SaveColors' ] = 'Применить визуальную схему',
	[ 'TeraLib.LoadPreset' ] = 'Загрузить тему',
	[ 'TeraLib.LoadPresetAndReset' ] = 'Применить тему',
	[ 'TeraLib.SavePreset' ] = 'Сохранить тему',
	[ 'TeraLib.RemovePreset' ] = 'Удалить тему',
	[ 'TeraLib.Theme.BuiltInName' ] = 'Встроенная тема «{1}» уже существует',
	[ 'TeraLib.Theme.BuiltInReadOnly' ] = 'Встроенные темы нельзя изменить или удалить, создайте новую тему',
	[ 'TeraLib.Preview' ] = 'Предпросмотр',
	[ 'TeraLib.FillBlocks' ] = 'Блочное заполнение',
	[ 'TeraLib.ButtonsOutlined' ] = 'Контурные кнопки',
	[ 'TeraLib.NotifyLayout.Bottom' ] = 'Снизу, как в Steam',
	[ 'TeraLib.NotifyLayout.Side' ] = 'Сбоку',
	[ 'TeraLib.NotifyLayout.Center' ] = 'Сбоку по центру',
	[ 'TeraLib.Section.Colors' ] = 'Основные цвета',
	[ 'TeraLib.Color.NotifyError' ] = 'Ошибка',
	[ 'TeraLib.Color.NotifyHint' ] = 'Подсказка',
	[ 'TeraLib.Color.NotifyUndo' ] = 'Отмена',
	[ 'TeraLib.Color.NotifyCleanup' ] = 'Очистка',
	[ 'TeraLib.Section.Buttons' ] = 'Кнопки',
	[ 'TeraLib.Section.Notifications' ] = 'Уведомления',
	[ 'TeraLib.NewPreset' ] = 'Создать тему',
	[ 'TeraLib.InsertName' ] = 'Введите название',
	[ 'TeraLib.Create' ] = 'Создать',
	[ 'TeraLib.About' ] = 'О TeraLib',
	[ 'TeraLib.Explanation' ] = [[TeraLib - библиотека для Garry's Mod с унифицированными подсистемами для разработки аддонов: общий набор VGUI-компонентов с настраиваемыми темами, локализация, работа с базой данных поверх SQLite/MySQL и логгер.
	Для игрока это означает единообразный и настраиваемый интерфейс во всех аддонах, использующих TeraLib, - без подмены стандартных элементов Garry's Mod.
	Если вы разработчик и хотите использовать TeraLib в своих проектах, на панели ниже - ссылка на Workshop-страницу аддона с материалами для разработчиков.]],
	[ 'TeraLib.TestDrawText' ] = 'Этот текст должен отображать возможность TeraLib работать с текстом и автоматическим его переносом по строкам. Всё, что вы видите сейчас - это одна строка, переданная аргументом в функцию отрисовки и обработанная автоматически, никто переносы не расставлял',
	[ 'TeraLib.Warn.DuplicateSheet' ] = 'PropertySheetVertical: повторяющееся название вкладки "%s", OpenPage по названию теперь открывает вкладку №%d, вкладка №%d доступна только по номеру',
	[ 'reset' ] = 'Сбросить',
	[ 'noname' ] = 'Без названия',
	[ 'nothing' ] = 'А тута пусто... Пока',
}

TeraLib.lang.uk = {
	[ 'TeraLib.poweredby' ] = 'Створено за допомогою TeraLib',
	[ 'TeraLib.download' ] = 'Створити свій аддон з TeraLib!',
	[ 'TeraLib.ClickToOpen' ] = '<< Натисніть на одну з кнопок ліворуч для вибору сторінки',
	[ 'TeraLib.Settings' ] = 'Керування TeraLib',
	[ 'TeraLib.vgui' ] = 'Зовнішній вигляд',
	[ 'TeraLib.Color.Background' ] = 'Фон',
	[ 'TeraLib.Color.Surface' ] = 'Поверхня',
	[ 'TeraLib.Color.SurfaceAlt' ] = 'Альтернативна поверхня',
	[ 'TeraLib.Color.Button' ] = 'Кнопка',
	[ 'TeraLib.Color.ButtonHover' ] = 'Кнопка при наведенні',
	[ 'TeraLib.Color.Accent' ] = 'Акцент (анімація кнопок)',
	[ 'TeraLib.Color.Active' ] = 'Активний елемент',
	[ 'TeraLib.Color.ScrollTrack' ] = 'Доріжка прокрутки',
	[ 'TeraLib.Color.ScrollGrip' ] = 'Повзунок прокрутки',
	[ 'TeraLib.Color.SwitchOn' ] = 'Перемикач увімкнено',
	[ 'TeraLib.Color.SwitchOff' ] = 'Перемикач вимкнено',
	[ 'TeraLib.SaveColors' ] = 'Застосувати візуальну схему',
	[ 'TeraLib.LoadPreset' ] = 'Завантажити тему',
	[ 'TeraLib.LoadPresetAndReset' ] = 'Застосувати тему',
	[ 'TeraLib.SavePreset' ] = 'Зберегти тему',
	[ 'TeraLib.RemovePreset' ] = 'Видалити тему',
	[ 'TeraLib.Theme.BuiltInName' ] = 'Вбудована тема «{1}» вже існує',
	[ 'TeraLib.Theme.BuiltInReadOnly' ] = 'Вбудовані теми не можна змінити або видалити, створіть нову тему',
	[ 'TeraLib.Preview' ] = 'Попередній перегляд',
	[ 'TeraLib.FillBlocks' ] = 'Блокове заповнення',
	[ 'TeraLib.ButtonsOutlined' ] = 'Контурні кнопки',
	[ 'TeraLib.NotifyLayout.Bottom' ] = 'Знизу, як у Steam',
	[ 'TeraLib.NotifyLayout.Side' ] = 'Збоку',
	[ 'TeraLib.NotifyLayout.Center' ] = 'Збоку по центру',
	[ 'TeraLib.Section.Colors' ] = 'Основні кольори',
	[ 'TeraLib.Color.NotifyError' ] = 'Помилка',
	[ 'TeraLib.Color.NotifyHint' ] = 'Підказка',
	[ 'TeraLib.Color.NotifyUndo' ] = 'Скасування',
	[ 'TeraLib.Color.NotifyCleanup' ] = 'Очищення',
	[ 'TeraLib.Section.Buttons' ] = 'Кнопки',
	[ 'TeraLib.Section.Notifications' ] = 'Сповіщення',
	[ 'TeraLib.NewPreset' ] = 'Створити тему',
	[ 'TeraLib.InsertName' ] = 'Введіть назву',
	[ 'TeraLib.Create' ] = 'Створити',
	[ 'TeraLib.About' ] = 'Про TeraLib',
	[ 'TeraLib.Explanation' ] = [[TeraLib - бібліотека для Garry's Mod з уніфікованими підсистемами для розробки аддонів: спільний набір VGUI-компонентів з налаштовуваними темами, локалізація, робота з базою даних поверх SQLite/MySQL та логер.
	Для гравця це означає однаковий і налаштовуваний інтерфейс у всіх аддонах, що використовують TeraLib, - без підміни стандартних елементів Garry's Mod.
	Якщо ви розробник і хочете використовувати TeraLib у своїх проєктах, на панелі нижче - посилання на Workshop-сторінку аддона з матеріалами для розробників.]],
	[ 'TeraLib.TestDrawText' ] = 'Цей текст має демонструвати можливість TeraLib працювати з текстом і автоматично переносити його по рядках. Усе, що ви бачите зараз, - це один рядок, переданий аргументом у функцію відмальовування та оброблений автоматично, ніхто переноси не розставляв',
	[ 'TeraLib.Warn.DuplicateSheet' ] = 'PropertySheetVertical: повторювана назва вкладки "%s", OpenPage за назвою тепер відкриває вкладку №%d, вкладка №%d доступна лише за номером',
	[ 'reset' ] = 'Скинути',
	[ 'noname' ] = 'Без назви',
	[ 'nothing' ] = 'А тут порожньо... Поки що',
}

TeraLib.SetReady( 'lang' )
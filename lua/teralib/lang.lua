
local DEFAULT_LANG = 'en'

local CALLER_STACK_LEVEL = 2
local LAST_DIGIT = 10
local LAST_TWO_DIGITS = 100
-- Границы «подросткового» диапазона, который в славянских языках всегда идёт с формой many (11-14 секунд)
local SLAVIC_TEEN_START = 11
local SLAVIC_TEEN_END = 14
local SLAVIC_FEW_START = 2
local SLAVIC_FEW_END = 4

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

	if TeraLib.lang[ lang ][ keyPhrase ] ~= nil then
		TeraLib.logger:Warn( 'Lang', TeraLib.lang.GetPhrase( 'TeraLib.DuplicateEntry' ), keyPhrase, lang, debug.getinfo( CALLER_STACK_LEVEL, 'S' ).short_src )
	end

	TeraLib.lang[ lang ][ keyPhrase ] = phrase
	if CLIENT then TeraLib.lang.cache = {} end

end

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

TeraLib.lang.plural = {}

TeraLib.lang.PLURAL_ONE = 'one'
TeraLib.lang.PLURAL_FEW = 'few'
TeraLib.lang.PLURAL_MANY = 'many'

local function slavicPlural( count )

	local rem100 = count % LAST_TWO_DIGITS
	if rem100 >= SLAVIC_TEEN_START and rem100 <= SLAVIC_TEEN_END then return TeraLib.lang.PLURAL_MANY end

	local rem10 = count % LAST_DIGIT
	if rem10 == 1 then return TeraLib.lang.PLURAL_ONE end
	if rem10 >= SLAVIC_FEW_START and rem10 <= SLAVIC_FEW_END then return TeraLib.lang.PLURAL_FEW end

	return TeraLib.lang.PLURAL_MANY

end

local function defaultPlural( count )
	return count == 1 and TeraLib.lang.PLURAL_ONE or TeraLib.lang.PLURAL_MANY
end

function TeraLib.lang.AddPluralRule( lang, rule )
	TeraLib.lang.plural[ lang ] = rule
end

-- Возвращает ключ формы слова ('one'/'few'/'many') для числа на указанном языке
function TeraLib.lang.GetPluralForm( count, lang )

	if SERVER and isentity( lang ) and lang:IsPlayer() then
		lang = lang:GetInfo( 'gmod_language' )
	end

	local targetLang = isstring( lang ) and lang or TeraLib.lang.cur or DEFAULT_LANG
	local rule = TeraLib.lang.plural[ targetLang ] or defaultPlural

	return rule( count )

end

TeraLib.lang.AddPluralRule( 'ru', slavicPlural )
TeraLib.lang.AddPluralRule( 'uk', slavicPlural )

TeraLib.lang.cur = getCurLang()

cvars.AddChangeCallback( 'gmod_language', function( _, _, newVal )

	TeraLib.lang.cur = newVal
	TeraLib.lang.cache = {}
	hook.Run( 'TeraLib.vgui.Reload' )

end, 'TeraLib.lang.UpdateLanguage' )

TeraLib.lang.en = {
	[ 'TeraLib.Time.Second.one' ] = 'second',
	[ 'TeraLib.Time.Second.few' ] = 'seconds',
	[ 'TeraLib.Time.Second.many' ] = 'seconds',
	[ 'TeraLib.Time.Minute.one' ] = 'minute',
	[ 'TeraLib.Time.Minute.few' ] = 'minutes',
	[ 'TeraLib.Time.Minute.many' ] = 'minutes',
	[ 'TeraLib.Time.Hour.one' ] = 'hour',
	[ 'TeraLib.Time.Hour.few' ] = 'hours',
	[ 'TeraLib.Time.Hour.many' ] = 'hours',
	[ 'TeraLib.Time.Day.one' ] = 'day',
	[ 'TeraLib.Time.Day.few' ] = 'days',
	[ 'TeraLib.Time.Day.many' ] = 'days',
	[ 'TeraLib.Time.Month.one' ] = 'month',
	[ 'TeraLib.Time.Month.few' ] = 'months',
	[ 'TeraLib.Time.Month.many' ] = 'months',
	[ 'TeraLib.Time.Year.one' ] = 'year',
	[ 'TeraLib.Time.Year.few' ] = 'years',
	[ 'TeraLib.Time.Year.many' ] = 'years',
	[ 'TeraLib.DuplicateEntry' ] = 'Localization collision on key %s for language %s! Overwritten by %s',
	[ 'TeraLib.poweredby' ] = 'Powered by TeraLib',
	[ 'TeraLib.download' ] = 'Create your own addon with TeraLib!',
	[ 'TeraLib.ClickToOpen' ] = '<< Press one of the buttons on the left to select a page',
	[ 'TeraLib.Settings' ] = 'TeraLib control',
	[ 'TeraLib.vgui' ] = 'Appearance',
	[ 'TeraLib.Color.Background' ] = 'Background',
	[ 'TeraLib.Color.Surface' ] = 'Surface',
	[ 'TeraLib.Color.SurfaceAlt' ] = 'Alternate surface',
	[ 'TeraLib.Color.Text' ] = 'Text',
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
	[ 'TeraLib.Section.Switches' ] = 'Switches',
	[ 'TeraLib.Section.Windows' ] = 'Windows',
	[ 'TeraLib.Section.Text' ] = 'Text',
	[ 'TeraLib.DefaultHover' ] = 'Animate buttons on hover',
	[ 'TeraLib.HoverAnim.LeftToRight' ] = 'Animation: left to right',
	[ 'TeraLib.HoverAnim.SidesToCenter' ] = 'Animation: sides to center',
	[ 'TeraLib.HoverAnim.CenterToSides' ] = 'Animation: center to sides',
	[ 'TeraLib.HoverAnim.BottomToTop' ] = 'Animation: bottom to top',
	[ 'TeraLib.HoverAnim.Stripe' ] = 'Animation: running stripe',
	[ 'TeraLib.ClickSound.Off' ] = 'Click sound: off',
	[ 'TeraLib.ClickSound.Shutter' ] = 'Click sound: empty gun',
	[ 'TeraLib.ClickSound.GMod' ] = 'Click sound: Garry\'s Mod menu',
	[ 'TeraLib.ClickSound.Switch' ] = 'Click sound: light switch',
	[ 'TeraLib.ClickSound.Button' ] = 'Click sound: interface button',
	[ 'TeraLib.WindowAnim.Center' ] = 'Opening: from the center',
	[ 'TeraLib.WindowAnim.Tube' ] = 'Opening: like a TV tube',
	[ 'TeraLib.WindowAnim.Roll' ] = 'Opening: roll',
	[ 'TeraLib.AnimSpeed' ] = 'Animation speed: {1}%',
	[ 'TeraLib.FontSize' ] = 'Text size: {1}',
	[ 'TeraLib.NotifyStyle.Auto' ] = 'Style: as the addon chooses',
	[ 'TeraLib.NotifyStyle.GMod' ] = 'Style: always Garry\'s Mod',
	[ 'TeraLib.NotifyStyle.TeraLib' ] = 'Style: always TeraLib',
	[ 'TeraLib.SwitchStyle.Square' ] = 'Square',
	[ 'TeraLib.SwitchStyle.Circle' ] = 'Circle',
	[ 'TeraLib.SwitchStyle.SquareHandle' ] = 'Square with a handle',
	[ 'TeraLib.SwitchStyle.SquareOutline' ] = 'Square outline with a handle',
	[ 'TeraLib.SwitchStyle.RoundHandle' ] = 'Round with a handle',
	[ 'TeraLib.SwitchStyle.RoundOutline' ] = 'Round outline with a handle',
	[ 'TeraLib.NewPreset' ] = 'New theme',
	[ 'TeraLib.InsertName' ] = 'Insert name',
	[ 'TeraLib.Create' ] = 'Create',
	[ 'TeraLib.About' ] = 'About TeraLib',
	[ 'TeraLib.SeeAlso' ] = 'See also',
	[ 'TeraLib.SeeAlso.Intro' ] = 'Our other addons built on TeraLib',
	[ 'TeraLib.SeeAlso.Open' ] = 'Open in the Workshop',
	[ 'TeraLib.SeeAlso.Installed' ] = 'Installed',
	[ 'TeraLib.SeeAlso.Wiki' ] = 'TeraWiki',
	[ 'TeraLib.SeeAlso.Wiki.Description' ] = 'An interactive wiki for players and developers: how to use TeraLib and the addons built on it, with live examples.',
	[ 'TeraLib.SeeAlso.Selector' ] = 'TeraModel',
	[ 'TeraLib.SeeAlso.Selector.Description' ] = 'The player model selector in the TeraLib style: models, skins, bodygroups and colors, applied without respawning.',
	[ 'TeraLib.SeeAlso.SkinBlacklist' ] = 'TeraSkinBlock',
	[ 'TeraLib.SeeAlso.SkinBlacklist.Description' ] = 'Forbids player models, skins and bodygroups on the server, the forbidden ones are replaced with allowed ones.',
	[ 'TeraLib.Wiki' ] = 'TeraWiki',
	[ 'TeraLib.Explanation' ] = [[TeraLib is a Garry's Mod library that bundles unified subsystems for addon development: a shared set of themeable VGUI components, localisation, a database wrapper over SQLite/MySQL, and a logger.
	For players this means a consistent, customisable look across every addon built on TeraLib - without replacing the stock Garry's Mod UI.
	If you're a developer who'd like to use TeraLib in your own projects, the panel below links to the addon's Workshop page, where developer-oriented materials are collected.]],
	[ 'TeraLib.Warn.DuplicateSheet' ] = 'PropertySheetVertical: duplicate sheet name "%s", OpenPage by name now opens sheet #%d, sheet #%d is reachable by index only',
	[ 'reset' ] = 'Reset',
	[ 'noname' ] = 'No Name',
	[ 'nothing' ] = 'Nothing here but crickets... For now'
}

TeraLib.lang.ru = {
	[ 'TeraLib.Time.Second.one' ] = 'секунда',
	[ 'TeraLib.Time.Second.few' ] = 'секунды',
	[ 'TeraLib.Time.Second.many' ] = 'секунд',
	[ 'TeraLib.Time.Minute.one' ] = 'минута',
	[ 'TeraLib.Time.Minute.few' ] = 'минуты',
	[ 'TeraLib.Time.Minute.many' ] = 'минут',
	[ 'TeraLib.Time.Hour.one' ] = 'час',
	[ 'TeraLib.Time.Hour.few' ] = 'часа',
	[ 'TeraLib.Time.Hour.many' ] = 'часов',
	[ 'TeraLib.Time.Day.one' ] = 'день',
	[ 'TeraLib.Time.Day.few' ] = 'дня',
	[ 'TeraLib.Time.Day.many' ] = 'дней',
	[ 'TeraLib.Time.Month.one' ] = 'месяц',
	[ 'TeraLib.Time.Month.few' ] = 'месяца',
	[ 'TeraLib.Time.Month.many' ] = 'месяцев',
	[ 'TeraLib.Time.Year.one' ] = 'год',
	[ 'TeraLib.Time.Year.few' ] = 'года',
	[ 'TeraLib.Time.Year.many' ] = 'лет',
	[ 'TeraLib.DuplicateEntry' ] = 'Обнаружена коллизия при установке локализации для ключа %s на языке %s! Перезаписано из %s',
	[ 'TeraLib.poweredby' ] = 'Создано с помощью TeraLib',
	[ 'TeraLib.download' ] = 'Создать свой аддон с TeraLib!',
	[ 'TeraLib.ClickToOpen' ] = '<< Нажмите на одну из клавиш слева для выбора страницы',
	[ 'TeraLib.Settings' ] = 'Управление TeraLib',
	[ 'TeraLib.vgui' ] = 'Внешний вид',
	[ 'TeraLib.Color.Background' ] = 'Фон',
	[ 'TeraLib.Color.Surface' ] = 'Поверхность',
	[ 'TeraLib.Color.SurfaceAlt' ] = 'Альтернативная поверхность',
	[ 'TeraLib.Color.Text' ] = 'Текст',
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
	[ 'TeraLib.Section.Switches' ] = 'Переключатели',
	[ 'TeraLib.Section.Windows' ] = 'Окна',
	[ 'TeraLib.Section.Text' ] = 'Текст',
	[ 'TeraLib.DefaultHover' ] = 'Анимация кнопок при наведении',
	[ 'TeraLib.HoverAnim.LeftToRight' ] = 'Анимация: слева направо',
	[ 'TeraLib.HoverAnim.SidesToCenter' ] = 'Анимация: от краёв к центру',
	[ 'TeraLib.HoverAnim.CenterToSides' ] = 'Анимация: от центра к краям',
	[ 'TeraLib.HoverAnim.BottomToTop' ] = 'Анимация: снизу вверх',
	[ 'TeraLib.HoverAnim.Stripe' ] = 'Анимация: бегущая полоса',
	[ 'TeraLib.ClickSound.Off' ] = 'Звук клика: выключен',
	[ 'TeraLib.ClickSound.Shutter' ] = 'Звук клика: пустой магазин',
	[ 'TeraLib.ClickSound.GMod' ] = 'Звук клика: меню Garry\'s Mod',
	[ 'TeraLib.ClickSound.Switch' ] = 'Звук клика: выключатель',
	[ 'TeraLib.ClickSound.Button' ] = 'Звук клика: кнопка интерфейса',
	[ 'TeraLib.WindowAnim.Center' ] = 'Открытие: из центра',
	[ 'TeraLib.WindowAnim.Tube' ] = 'Открытие: как кинескоп',
	[ 'TeraLib.WindowAnim.Roll' ] = 'Открытие: рулон',
	[ 'TeraLib.AnimSpeed' ] = 'Скорость анимаций: {1}%',
	[ 'TeraLib.FontSize' ] = 'Размер текста: {1}',
	[ 'TeraLib.NotifyStyle.Auto' ] = 'Стиль: как выбрал аддон',
	[ 'TeraLib.NotifyStyle.GMod' ] = 'Стиль: всегда Garry\'s Mod',
	[ 'TeraLib.NotifyStyle.TeraLib' ] = 'Стиль: всегда TeraLib',
	[ 'TeraLib.SwitchStyle.Square' ] = 'Квадрат',
	[ 'TeraLib.SwitchStyle.Circle' ] = 'Круг',
	[ 'TeraLib.SwitchStyle.SquareHandle' ] = 'Квадратный с ползунком',
	[ 'TeraLib.SwitchStyle.SquareOutline' ] = 'Квадратный контур с ползунком',
	[ 'TeraLib.SwitchStyle.RoundHandle' ] = 'Круглый с ползунком',
	[ 'TeraLib.SwitchStyle.RoundOutline' ] = 'Круглый контур с ползунком',
	[ 'TeraLib.NewPreset' ] = 'Создать тему',
	[ 'TeraLib.InsertName' ] = 'Введите название',
	[ 'TeraLib.Create' ] = 'Создать',
	[ 'TeraLib.About' ] = 'О TeraLib',
	[ 'TeraLib.SeeAlso' ] = 'Смотрите также',
	[ 'TeraLib.SeeAlso.Intro' ] = 'Другие наши аддоны на TeraLib',
	[ 'TeraLib.SeeAlso.Open' ] = 'Открыть в Workshop',
	[ 'TeraLib.SeeAlso.Installed' ] = 'Установлен',
	[ 'TeraLib.SeeAlso.Wiki' ] = 'TeraWiki',
	[ 'TeraLib.SeeAlso.Wiki.Description' ] = 'Интерактивная вики для игроков и разработчиков: как пользоваться TeraLib и аддонами на ней, с живыми примерами.',
	[ 'TeraLib.SeeAlso.Selector' ] = 'TeraModel',
	[ 'TeraLib.SeeAlso.Selector.Description' ] = 'Селектор модели игрока в стиле TeraLib: модели, скины, бадигруппы и цвета, применение без возрождения.',
	[ 'TeraLib.SeeAlso.SkinBlacklist' ] = 'TeraSkinBlock',
	[ 'TeraLib.SeeAlso.SkinBlacklist.Description' ] = 'Запрещает модели игроков, скины и бадигруппы на сервере, запрещённое заменяется разрешённым.',
	[ 'TeraLib.Wiki' ] = 'TeraWiki',
	[ 'TeraLib.Explanation' ] = [[TeraLib - библиотека для Garry's Mod с унифицированными подсистемами для разработки аддонов: общий набор VGUI-компонентов с настраиваемыми темами, локализация, работа с базой данных поверх SQLite/MySQL и логгер.
	Для игрока это означает единообразный и настраиваемый интерфейс во всех аддонах, использующих TeraLib, - без подмены стандартных элементов Garry's Mod.
	Если вы разработчик и хотите использовать TeraLib в своих проектах, на панели ниже - ссылка на Workshop-страницу аддона с материалами для разработчиков.]],
	[ 'TeraLib.Warn.DuplicateSheet' ] = 'PropertySheetVertical: повторяющееся название вкладки "%s", OpenPage по названию теперь открывает вкладку №%d, вкладка №%d доступна только по номеру',
	[ 'reset' ] = 'Сбросить',
	[ 'noname' ] = 'Без названия',
	[ 'nothing' ] = 'А тута пусто... Пока',
}

TeraLib.lang.uk = {
	[ 'TeraLib.Time.Second.one' ] = 'секунда',
	[ 'TeraLib.Time.Second.few' ] = 'секунди',
	[ 'TeraLib.Time.Second.many' ] = 'секунд',
	[ 'TeraLib.Time.Minute.one' ] = 'хвилина',
	[ 'TeraLib.Time.Minute.few' ] = 'хвилини',
	[ 'TeraLib.Time.Minute.many' ] = 'хвилин',
	[ 'TeraLib.Time.Hour.one' ] = 'година',
	[ 'TeraLib.Time.Hour.few' ] = 'години',
	[ 'TeraLib.Time.Hour.many' ] = 'годин',
	[ 'TeraLib.Time.Day.one' ] = 'день',
	[ 'TeraLib.Time.Day.few' ] = 'дні',
	[ 'TeraLib.Time.Day.many' ] = 'днів',
	[ 'TeraLib.Time.Month.one' ] = 'місяць',
	[ 'TeraLib.Time.Month.few' ] = 'місяці',
	[ 'TeraLib.Time.Month.many' ] = 'місяців',
	[ 'TeraLib.Time.Year.one' ] = 'рік',
	[ 'TeraLib.Time.Year.few' ] = 'роки',
	[ 'TeraLib.Time.Year.many' ] = 'років',
	[ 'TeraLib.DuplicateEntry' ] = 'Виявлено колізію при встановленні локалізації для ключа %s мовою %s! Перезаписано з %s',
	[ 'TeraLib.poweredby' ] = 'Створено за допомогою TeraLib',
	[ 'TeraLib.download' ] = 'Створити свій аддон з TeraLib!',
	[ 'TeraLib.ClickToOpen' ] = '<< Натисніть на одну з кнопок ліворуч для вибору сторінки',
	[ 'TeraLib.Settings' ] = 'Керування TeraLib',
	[ 'TeraLib.vgui' ] = 'Зовнішній вигляд',
	[ 'TeraLib.Color.Background' ] = 'Фон',
	[ 'TeraLib.Color.Surface' ] = 'Поверхня',
	[ 'TeraLib.Color.SurfaceAlt' ] = 'Альтернативна поверхня',
	[ 'TeraLib.Color.Text' ] = 'Текст',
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
	[ 'TeraLib.Section.Switches' ] = 'Перемикачі',
	[ 'TeraLib.Section.Windows' ] = 'Вікна',
	[ 'TeraLib.Section.Text' ] = 'Текст',
	[ 'TeraLib.DefaultHover' ] = 'Анімація кнопок при наведенні',
	[ 'TeraLib.HoverAnim.LeftToRight' ] = 'Анімація: зліва направо',
	[ 'TeraLib.HoverAnim.SidesToCenter' ] = 'Анімація: від країв до центру',
	[ 'TeraLib.HoverAnim.CenterToSides' ] = 'Анімація: від центру до країв',
	[ 'TeraLib.HoverAnim.BottomToTop' ] = 'Анімація: знизу вгору',
	[ 'TeraLib.HoverAnim.Stripe' ] = 'Анімація: біжуча смуга',
	[ 'TeraLib.ClickSound.Off' ] = 'Звук кліку: вимкнений',
	[ 'TeraLib.ClickSound.Shutter' ] = 'Звук кліку: порожній магазин',
	[ 'TeraLib.ClickSound.GMod' ] = 'Звук кліку: меню Garry\'s Mod',
	[ 'TeraLib.ClickSound.Switch' ] = 'Звук кліку: вимикач',
	[ 'TeraLib.ClickSound.Button' ] = 'Звук кліку: кнопка інтерфейсу',
	[ 'TeraLib.WindowAnim.Center' ] = 'Відкриття: з центру',
	[ 'TeraLib.WindowAnim.Tube' ] = 'Відкриття: як кінескоп',
	[ 'TeraLib.WindowAnim.Roll' ] = 'Відкриття: рулон',
	[ 'TeraLib.AnimSpeed' ] = 'Швидкість анімацій: {1}%',
	[ 'TeraLib.FontSize' ] = 'Розмір тексту: {1}',
	[ 'TeraLib.NotifyStyle.Auto' ] = 'Стиль: як вибрав аддон',
	[ 'TeraLib.NotifyStyle.GMod' ] = 'Стиль: завжди Garry\'s Mod',
	[ 'TeraLib.NotifyStyle.TeraLib' ] = 'Стиль: завжди TeraLib',
	[ 'TeraLib.SwitchStyle.Square' ] = 'Квадрат',
	[ 'TeraLib.SwitchStyle.Circle' ] = 'Коло',
	[ 'TeraLib.SwitchStyle.SquareHandle' ] = 'Квадратний з повзунком',
	[ 'TeraLib.SwitchStyle.SquareOutline' ] = 'Квадратний контур з повзунком',
	[ 'TeraLib.SwitchStyle.RoundHandle' ] = 'Круглий з повзунком',
	[ 'TeraLib.SwitchStyle.RoundOutline' ] = 'Круглий контур з повзунком',
	[ 'TeraLib.NewPreset' ] = 'Створити тему',
	[ 'TeraLib.InsertName' ] = 'Введіть назву',
	[ 'TeraLib.Create' ] = 'Створити',
	[ 'TeraLib.About' ] = 'Про TeraLib',
	[ 'TeraLib.SeeAlso' ] = 'Дивіться також',
	[ 'TeraLib.SeeAlso.Intro' ] = 'Інші наші аддони на TeraLib',
	[ 'TeraLib.SeeAlso.Open' ] = 'Відкрити в Workshop',
	[ 'TeraLib.SeeAlso.Installed' ] = 'Встановлено',
	[ 'TeraLib.SeeAlso.Wiki' ] = 'TeraWiki',
	[ 'TeraLib.SeeAlso.Wiki.Description' ] = 'Інтерактивна вікі для гравців і розробників: як користуватися TeraLib та аддонами на ній, з живими прикладами.',
	[ 'TeraLib.SeeAlso.Selector' ] = 'TeraModel',
	[ 'TeraLib.SeeAlso.Selector.Description' ] = 'Селектор моделі гравця в стилі TeraLib: моделі, скіни, бадигрупи та кольори, застосування без відродження.',
	[ 'TeraLib.SeeAlso.SkinBlacklist' ] = 'TeraSkinBlock',
	[ 'TeraLib.SeeAlso.SkinBlacklist.Description' ] = 'Забороняє моделі гравців, скіни та бадигрупи на сервері, заборонене замінюється дозволеним.',
	[ 'TeraLib.Wiki' ] = 'TeraWiki',
	[ 'TeraLib.Explanation' ] = [[TeraLib - бібліотека для Garry's Mod з уніфікованими підсистемами для розробки аддонів: спільний набір VGUI-компонентів з налаштовуваними темами, локалізація, робота з базою даних поверх SQLite/MySQL та логер.
	Для гравця це означає однаковий і налаштовуваний інтерфейс у всіх аддонах, що використовують TeraLib, - без підміни стандартних елементів Garry's Mod.
	Якщо ви розробник і хочете використовувати TeraLib у своїх проєктах, на панелі нижче - посилання на Workshop-сторінку аддона з матеріалами для розробників.]],
	[ 'TeraLib.Warn.DuplicateSheet' ] = 'PropertySheetVertical: повторювана назва вкладки "%s", OpenPage за назвою тепер відкриває вкладку №%d, вкладка №%d доступна лише за номером',
	[ 'reset' ] = 'Скинути',
	[ 'noname' ] = 'Без назви',
	[ 'nothing' ] = 'А тут порожньо... Поки що',
}

TeraLib.SetReady( 'lang' )
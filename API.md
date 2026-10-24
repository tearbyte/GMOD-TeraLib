# TeraLib — API Reference

Модули: [Core](#core) · [Logger](#logger) · [Lang](#lang) · [Enums](#enums) · [DB](#db) · [Net](#net) · [Notify](#notify) · [PlayerInit](#playerinit) · [Util](#util) · [Draw](#draw) · [VGUI](#vgui)

---

## Core

Загрузчик: `lua/autorun/!!!___teralib_init.lua`. Файлы `lua/autorun/` всех аддонов загружаются по алфавиту имени файла; префикс `!!!___` (`!` идёт в ASCII раньше цифр, букв и `_`) ставит TeraLib первой, чтобы её API и локализация были доступны остальным аддонам уже при их загрузке. Не переименовывайте файл без префикса.

Порядок загрузки модулей: shared (`lang`, `enums`, `logger`, `db`, `notify`) → server (`net`, `player_init`) → client.

| Имя | Описание |
|---|---|
| `TeraLib` | Глобальная таблица библиотеки |
| `TeraLib.WORKSHOP_ID` | ID аддона в Steam Workshop |
| `TeraLib.PrintLoad( str )` | Печать строки в рамке лога загрузки |
| `TeraLib.OnReady( phase, id, fn )` | Подписка на фазу готовности (см. ниже) |
| `TeraLib.IsReady( phase )` | Достигнута ли фаза |
| `TeraLib.SetReady( phase )` | Отметить фазу достигнутой и вызвать её хук (внутреннее) |

### Фазы готовности

TeraLib грузится раньше других аддонов, поэтому её Ready-хуки, вызываемые при загрузке, срабатывают до того, как чужой код успеет сделать `hook.Add`, — обычная подписка их просто пропустит. `TeraLib.OnReady` решает это: если фаза уже достигнута, `fn` вызывается сразу, и в любом случае функция остаётся подписанной на хук фазы (фаза `vgui` повторяется при каждой перезагрузке GUI).

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()
	TeraLib.vgui.settings:AddCategory( 'My addon', vgui.Create( 'DPanel' ) )
end )
```

| Фаза | Хук | Сторона | Когда достигается |
|---|---|---|---|
| `lang` | `TeraLib.lang.Ready` | shared | Загружены встроенные переводы |
| `util` | `TeraLib.util.Ready` | client | Загружен `TeraLib.util` |
| `loaded` | `TeraLib.Loaded` | shared | Загружены все модули |
| `vgui` | `TeraLib.vgui.Ready` | client | GUI создан (`InitPostEntity`) и после каждой перезагрузки GUI |

Хуки сохранены для совместимости, но подписываться на них напрямую не рекомендуется.

> **Устройство и планы.** Имена хуков фаз — локальная таблица `READY_HOOKS` в `lua/autorun/!!!___teralib_init.lua`, флаги — локальная `readyPhases` там же. Новая фаза = строка в `READY_HOOKS` + вызов `TeraLib.SetReady( 'имя' )` в нужном месте.
>
> Сейчас все фазы, кроме `vgui`, достигаются прямо во время загрузки файлов — так задумано: благодаря префиксу загрузчика модули (в частности локализация) готовы раньше чужих аддонов. При переделке инициализации можно сдвигать момент вызова `SetReady` (например, в `Initialize`), не трогая подписчиков: `OnReady` работает одинаково при любом порядке.
>
> Известные нюансы: при autorefresh файла с вызовом `OnReady` уже пройденная фаза вызовет `fn` повторно (например, вкладки настроек продублируются до `teralib_reload_gui`); autorefresh `!!!___teralib_init.lua` сбрасывает все флаги вместе с таблицей `TeraLib`.

---

## Logger

Уровневый цветной вывод в консоль. Таблица: `TeraLib.logger`. Файл: `lua/teralib/logger.lua` (shared).

Рекомендации по выбору уровня — в [LOGGER_GUIDE.md](LOGGER_GUIDE.md).

| Метод | Описание |
|---|---|
| `TeraLib.logger:Debug( category, message, ... )` | Уровень `DEBUG` |
| `TeraLib.logger:Info( category, message, ... )` | Уровень `INFO` |
| `TeraLib.logger:Warn( category, message, ... )` | Уровень `WARN` |
| `TeraLib.logger:Error( category, message, ... )` | Уровень `ERROR`, выводит stack trace |
| `TeraLib.logger:Fatal( category, message, ... )` | Уровень `FATAL`, выводит stack trace |
| `TeraLib.logger:Log( level, category, message, ... )` | Вывод с произвольным уровнем |
| `TeraLib.logger:SetMinLevel( level )` | Минимальный выводимый уровень (по умолчанию `INFO`) |
| `TeraLib.logger.minLevel` | Текущий минимальный уровень (поле, меняйте через `SetMinLevel`) |

`message` — строка формата `string.format`, `...` — её аргументы. Форматирование выполняется только если уровень проходит фильтр, но сами аргументы вычисляются всегда.

Уровни: `TeraLib.logger.levels` — `DEBUG = 1`, `INFO = 2`, `WARN = 3`, `ERROR = 4`, `FATAL = 5`.

Формат строки:
```
[TeraLib] 12:34:56: DB:MySQL [ERROR]: Connection failed: ...
```

---

## Lang

Подсистема локализации. Таблица: `TeraLib.lang`. Файл: `lua/teralib/lang.lua` (shared).

В отличие от стандартного `language.*`, модуль доступен и на сервере — например, для формирования уведомлений на серверной стороне. Клиентский язык синхронизируется с конваром `gmod_language`.

### `TeraLib.lang.GetPhrase( phrase [, lang] )`

Возвращает локализованную строку для ключа `phrase`.

Порядок поиска:
1. Клиентский кэш `TeraLib.lang.cache` (только клиент и только для текущего языка)
2. `TeraLib.lang[lang]` — переданный или текущий язык (`TeraLib.lang.cur`)
3. `TeraLib.lang.en` — английский фолбэк
4. Стандартная `language.GetPhrase` (только клиент)
5. Сам ключ `phrase`

| Параметр | Тип | Описание |
|---|---|---|
| `phrase` | `string` | Ключ фразы. Не-строка возвращается как есть |
| `lang` | `string` \| `Player` | Опциональный код языка (`'ru'`, `'en'`, …). По умолчанию — текущий. На сервере можно передать игрока — язык возьмётся из его `gmod_language`. Сервер узнаёт язык игрока при подключении: если сменить язык на ходу, до перезахода на сервере останется старый |

**Возвращает:** `string`

---

### `TeraLib.lang.Add( lang, keyPhrase, phrase )`

Регистрирует перевод для указанного языка и сбрасывает клиентский кэш.

| Параметр | Тип | Описание |
|---|---|---|
| `lang` | `string` | Код языка (`'ru'`, `'en'`, …) |
| `keyPhrase` | `string` | Ключ |
| `phrase` | `string` | Локализованная строка |

---

### `TeraLib.lang.Format( text [, lang] )`

Превращает «текст» в строку. Так описываются все тексты модуля [Notify](#notify).

| Вид `text` | Результат |
|---|---|
| `'Phrase.Key'` | `GetPhrase` — перевод ключа |
| `'Произвольный текст'` | Строка как есть: `GetPhrase` возвращает её, если такого ключа нет |
| `{ template, args... }` | `template` (ключ или произвольная строка) с подстановкой аргументов |

В шаблоне `{1}`, `{2}`… — позиционные аргументы (элементы таблицы после шаблона), `{name}` — именованные. Строковые аргументы вставляются **как есть** (ник игрока не превратится в перевод совпавшего ключа), таблицы разбираются рекурсивно — так локализуется сам аргумент, остальное проходит через `tostring`. Плейсхолдер без аргумента остаётся в тексте.

```lua
TeraLib.lang.Add( 'en', 'MyAddon.Killed', '{killer} killed {1} with {2}' )
TeraLib.lang.Add( 'ru', 'MyAddon.Killed', '{killer} убил {1} из {2}' )

TeraLib.lang.Format( { 'MyAddon.Killed', 'Bob', { 'MyAddon.AR2' }, killer = 'Alice' } )
-- ru: Alice убил Bob из импульсной винтовки
```

`lang` — как у `GetPhrase`, на сервере можно передать игрока.

**Возвращает:** `string`

---

### Встроенные языки

| Код | Описание |
|---|---|
| `en` | Английский (фолбэк) |
| `ru` | Русский |
| `uk` | Украинский |

---

### Поля и хуки

| Имя | Описание |
|---|---|
| `TeraLib.lang.cur` | Текущий код языка (на сервере всегда `'en'`) |
| `TeraLib.lang.cache` | Клиентский кэш фраз |
| Фаза `lang` | Встроенные переводы загружены — `TeraLib.OnReady( 'lang', id, fn )` |
| Хук `TeraLib.vgui.Reload` | Вызывается при смене `gmod_language`, перестраивает GUI |

---

## Enums

Файл: `lua/teralib/enums.lua`. Глобальные константы, только клиент.

| Группа | Константы |
|---|---|
| Стили кнопок | `BASIC = 1` (заливка), `TRANSPARENT = 2` (контур) — см. `buttonStyle` |
| Анимации fraction | `LEFTTORIGHT = 1`, `SIDETOCENTER = 2`, `CENTERTOSIDE = 3`, `DOWNTOTOP = 4` (для стиля 5 «бегущая полоска» константы нет) |
| Анимации окна | `ZEROTOFULL = 1`, `SHUTTER = 2`, `TVLIKE = 3` |
| Типы тумблеров | `BOX = 1`, `SQUARE = 2`, `ROUND = 3` (покрывают только стили 1–3 из 6) |
| Стили заполнения | `FILL_SOLID = 1`, `FILL_BLOCKS = 2` — сплошная заливка или блоки, как в Windows XP (см. `fillStyle`) |

---

## DB

Обёртка над БД с единым API для SQLite и MySQL (через MySQLoo). Таблица: `TeraLib.db`. Файлы: `lua/teralib/db.lua`, `lua/teralib/db/` (shared, драйвер MySQLoo — только сервер).

Активный драйвер выбирается при загрузке: на сервере, если установлен бинарный модуль `mysqloo` — MySQL, иначе SQLite; на клиенте всегда SQLite.

Независимо от активного драйвера при каждой загрузке на обеих сторонах создаётся и подключается встроенный экземпляр SQLite (`sv.db` на сервере, `cl.db` на клиенте) и регистрируется под именем `TeraLib.db.BUILTIN_SQLITE` (`'SQLite'`): `TeraLib.db:Get( 'SQLite' )`. Его подключение тоже вызывает хук `TeraLib.db.Connected`.

Драйверы взаимозаменяемы: вызывающий код пишется один раз и работает на любом из них (оставшиеся различия — в разделе «Различия драйверов» ниже). Эталон поведения — драйвер MySQLoo.

Особенности SQLite:
- запросы выполняются сразу (`sql.QueryTyped`), но колбэки вызываются на следующем кадре, как на MySQL;
- транзакция (`CreateTransaction`, `QueryMany`) выполняет запросы по одному внутри `BEGIN`/`COMMIT`, при ошибке делает `ROLLBACK`;
- категория логов — `DB:SQLite`.

### `TeraLib.db`

| Имя | Описание |
|---|---|
| `TeraLib.db:New( config )` | Создаёт экземпляр БД активного драйвера |
| `TeraLib.db:GetDriver()` | Активный драйвер (класс) |
| `TeraLib.db:GetType()` | Тип драйвера: `TeraLib.db.types.SQLITE` (`1`) или `TeraLib.db.types.MYSQL` (`2`) |
| `TeraLib.db:Register( name, db )` | Сохраняет экземпляр под именем |
| `TeraLib.db:Get( name )` | Возвращает сохранённый экземпляр |
| `TeraLib.db:GetDefaultDB()` | Общая БД для всех аддонов TeraLib: экземпляр, зарегистрированный под `TeraLib.db.DEFAULT_DB`, или встроенный SQLite, если такого нет (см. ниже) |
| `TeraLib.db.dataTypes` | Таблицы преобразования типов полей для каждого драйвера |
| `TeraLib.db.BUILTIN_SQLITE` | Имя встроенного экземпляра SQLite: `'SQLite'` |
| `TeraLib.db.DEFAULT_DB` | Имя общей БД: `'DefaultDB'` |

### Общая БД — `DefaultDB`

Чтобы все аддоны TeraLib работали с одной БД (например, общий MySQL на несколько серверов), зарегистрируйте её под именем `TeraLib.db.DEFAULT_DB` в фазе `loaded`:

```lua
TeraLib.OnReady( 'loaded', 'MyServer.DefaultDB', function()

	local db = TeraLib.db:New( { host = '127.0.0.1', user = 'root', pass = '', database = 'gmod', port = 3306 } )
	db:Connect()
	TeraLib.db:Register( TeraLib.db.DEFAULT_DB, db )

end )
```

Аддоны получают её через `TeraLib.db:GetDefaultDB()`; если `DefaultDB` не зарегистрирована, возвращается встроенный SQLite.

> Фаза `loaded` достигается ещё при загрузке TeraLib, поэтому `OnReady` вызывает функцию сразу — в порядке загрузки autorun-файлов. Вызывайте `GetDefaultDB` и инициализируйте свои данные не при загрузке файла, а на `InitPostEntity`, когда все autorun-файлы, включая регистрацию `DefaultDB`, уже выполнены.

`config` для MySQL: `{ host, user, pass, database, port }`. SQLite конфиг игнорирует.

### Методы экземпляра

| Метод | Описание |
|---|---|
| `db:Connect()` | Подключиться. Для SQLite сразу вызывает `OnConnectionSuccess` |
| `db:Disconnect()` | Отключиться |
| `db:Query( query [, args] [, callback] )` | Асинхронный запрос. Ничего не возвращает |
| `db:KAQuery( query [, args] [, callback] )` | Запрос с повторами (MySQL: до `MAX_RETRIES = 5` повторов при обрывах соединения, дедлоках и т.п.; список причин — `MYSQL_RETRY_REASONS` в `db/base.lua`, их же использует транзакция) |
| `db:QuerySync( query [, args] )` | Синхронный запрос, возвращает результат. Блокирует сервер до ответа БД — не использовать. Один раз на каждое место вызова пишет `WARN` с файлом и строкой |
| `db:QueryMany( query, argsList [, callback] )` | Выполняет `query` для каждого набора аргументов из `argsList` в одной транзакции через `CreateTransaction`: при ошибке откатываются все запросы. `results` в колбэке — список результатов каждого запроса |
| `db:CreateTransaction()` | Создаёт транзакцию: `tr:AddQuery( query [, args] )` добавляет запрос, `tr:Start( [callback] )` выполняет все запросы по принципу «всё или ничего». В колбэке `results` — список результатов каждого запроса по порядку. При ошибке оба драйвера откатывают транзакцию. На MySQL при временных ошибках (те же причины и лимит, что у `KAQuery`) транзакция повторяется целиком |
| `db:MakeTable( name, fields [, checkExists] )` | Кроссплатформенный `CREATE TABLE` |
| `db:BuildQuery( query, args )` | Подставляет `args` в плейсхолдеры `?` |
| `db:Escape( str [, forceNormal] )` | Экранирует строку и оборачивает в кавычки: по умолчанию в бэктики (идентификатор), с `forceNormal` — в `'` (значение). Одинаково на всех драйверах |

Запросы и `Escape` работают только после `Connect()` и до `Disconnect()`, иначе — Lua-ошибка `query without Connect()` на любом драйвере. На MySQL запросы, отправленные сразу после `Connect()`, ждут подключения в очереди MySQLoo.

Колбэк: `function( results, err )`, на всех драйверах вызывается асинхронно (не раньше следующего кадра).
- Успех: `results` — массив строк (`{}`, если строк нет), `err` = `nil`.
- Колонки со значением `NULL` в строке отсутствуют.
- Ошибка: `results` = `{}`, `err` — текст ошибки; ошибка также пишется в лог.

`QuerySync` возвращает массив строк (`{}`, если строк нет) или `nil` при ошибке.

`BuildQuery`: `nil` → `NULL`, числа — как есть, `bool` → `1`/`0`, остальное экранируется. Если аргументов меньше, чем `?`, пишет `WARN`.

### Поля `MakeTable`

```lua
db:MakeTable( 'players', {
	{ name = 'id', type = 'INT', unsigned = true, autoincrement = true, primarykey = true },
	{ name = 'steamid', type = 'VARCHAR', len = 32, unique = true },
	{ name = 'money', type = 'BIGINT', default = 0 },
	{ name = 'note', type = 'TEXT', nullable = true },
}, true )
```

| Ключ | Описание |
|---|---|
| `name` | Имя поля |
| `type` | Тип; автоматически преобразуется через `dataTypes` под драйвер |
| `len` | Длина (только MySQL) |
| `unsigned` | `UNSIGNED` |
| `nullable` | Разрешить `NULL` (по умолчанию `NOT NULL`) |
| `unique` | `UNIQUE` |
| `autoincrement` | `AUTO_INCREMENT` (только MySQL) |
| `primarykey` | `PRIMARY KEY` |
| `default` | Значение `DEFAULT` (подставляется как есть) |

### Колбэки и хуки драйвера

| Имя | Описание |
|---|---|
| `db:OnConnectionSuccess()` | Переопределяемый колбэк успешного подключения |
| `db:OnConnectionFailure( err )` | Переопределяемый колбэк ошибки подключения |
| Хук `TeraLib.db.Connected` | `( db )` — соединение установлено, `db` — экземпляр БД TeraLib |
| Хук `TeraLib.db.Failed` | `( db, err )` — ошибка подключения (SQLite не падает) |

### Различия драйверов

Принимают и возвращают драйверы одно и то же. Остались только типы значений, которые определяют сами `sql.QueryTyped` и MySQLoo:

| Что | MySQLoo | SQLite |
|---|---|---|
| `BIGINT` | число (точность теряется после 2⁵³) | число, после 2⁵³ — строка |
| `DECIMAL`, `YEAR` | строка | по типу хранения SQLite |

Приводите числа явно через `tonumber`, если колонка может быть `BIGINT`/`DECIMAL`.

### Пример

```lua
local db = TeraLib.db:New( { host = '127.0.0.1', user = 'root', pass = '', database = 'gmod', port = 3306 } )
TeraLib.db:Register( 'MyAddon', db )

function db:OnConnectionSuccess()
	self:Query( 'SELECT * FROM players WHERE steamid = ?', { '76561198000000000' }, function( results, err )
		if err then return end
		PrintTable( results )
	end )
end

db:Connect()
```

Транзакция:

```lua
local tr = db:CreateTransaction()
tr:AddQuery( 'UPDATE players SET money = money - ? WHERE steamid = ?', { 100, from } )
tr:AddQuery( 'UPDATE players SET money = money + ? WHERE steamid = ?', { 100, to } )
tr:Start( function( results, err )
	if err then return end -- Ни один из запросов не применился
end )
```

---

## Net

Файл: `lua/teralib/server/net.lua` (только сервер). Таблица: `TeraLib.net`.

### `TeraLib.net.SendTo( target )`

Отправляет начатое net-сообщение (вместо `net.Send`/`net.Broadcast`).

| `target` | Получатели |
|---|---|
| `nil` | Все игроки |
| `Player` | Один игрок |
| `{ Player, ... }` | Список игроков |
| `function( ply )` | Игроки, для которых функция вернула `true` |

```lua
net.Start( 'MyAddon.Report' )
net.WriteString( text )
TeraLib.net.SendTo( function( ply ) return ply:IsAdmin() end )
```

---

## PlayerInit

Файлы: `lua/teralib/client/player_init.lua`, `lua/teralib/server/player_init.lua`.

Клиент после `InitPostEntity` отправляет net-сообщение `TeraLib.playerInit.FullyInitialized`, сервер один раз на подключение вызывает хук:

| Хук | Аргументы | Описание |
|---|---|---|
| `TeraLib.PlayerFullyInitialized` | `ply` | Игрок полностью загрузился и может принимать net-сообщения |

---

## Notify

Сообщения в чат и уведомления на экране. Таблица: `TeraLib.notify`. Файл: `lua/teralib/notify.lua` (shared).

Тексты — в формате [`TeraLib.lang.Format`](#teraliblangformat-text--lang): ключ, произвольная строка или таблица с подстановкой. Перевод выполняется **на клиенте получателя**: сервер отправляет ключ и аргументы, и каждый игрок видит сообщение на своём языке.

На сервере у всех функций первым аргументом идёт `target` — кому отправить, в формате [`TeraLib.net.SendTo`](#teralibnetsendto-target).

### `TeraLib.Chat( [target,] ... )`

Сообщение в чат в стиле `chat.AddText`: цвета, тексты и игроки в любом порядке.

```lua
-- client
TeraLib.Chat( Color( 255, 80, 80 ), { 'MyAddon.Warn', ply:Nick() }, color_white, ' raw text' )

-- server: only admins
TeraLib.Chat( function( ply ) return ply:IsAdmin() end, Color( 255, 80, 80 ), 'MyAddon.AdminNote' )
```

### `TeraLib.Notify( [target,] text [, data] )`

Уведомление на экране.

| Ключ `data` | Тип | Описание |
|---|---|---|
| `type` | `number` | `TeraLib.notify.TYPE_GENERIC` (по умолчанию), `TYPE_ERROR`, `TYPE_UNDO`, `TYPE_HINT`, `TYPE_CLEANUP`. Совпадают со стандартными `NOTIFY_*`, которых нет на сервере |
| `length` | `number` | Время на экране в секундах (по умолчанию `5`). У прогресса — через сколько его убрать |
| `style` | `number` | `TeraLib.notify.STYLE_GMOD` (по умолчанию) или `STYLE_TERALIB` |
| `sound` | `string` \| `false` | Свой звук вместо звука типа или стиля, `false` — без звука |
| `progress` | `any` | Id уведомления-прогресса: висит до `TeraLib.notify.Kill` или до `length`. Повторный вызов с тем же id обновляет текст и заполнение на месте, без новой анимации |
| `fraction` | `number` | Заполнение полосы прогресса `0..1`. Без него — бесконечная бегущая полоса |
| `color` | `Color` | Только `STYLE_TERALIB`: фон |
| `icon` | `string` \| `IMaterial` | Только `STYLE_TERALIB`: иконка слева |
| `avatar` | `Player` \| `string` | Только `STYLE_TERALIB`: аватар игрока или SteamID64, если нет `icon` |
| `onClick` | `function` \| `string` | Только `STYLE_TERALIB`: вызывается по клику (при видимом курсоре), после чего уведомление уезжает. Строка — глобальный путь к функции, например `'MyAddon.OpenMenu'`: так колбэк можно передать с сервера |
| `clickArgs` | `table` | Только `STYLE_TERALIB`: аргументы для `onClick` |

```lua
-- server: everyone, 30 seconds before restart
TeraLib.Notify( nil, { 'MyAddon.Restart', 30 }, { type = TeraLib.notify.TYPE_HINT } )

-- client: progress
TeraLib.Notify( 'MyAddon.Loading', { progress = 'MyAddon.Load', fraction = 0.5 } )
TeraLib.notify.Kill( 'MyAddon.Load' )
```

| Стиль | Вид |
|---|---|
| `STYLE_GMOD` | Стандартное уведомление GMod, звук зависит от типа |
| `STYLE_TERALIB` | Уведомление TeraLib, см. [`TeraLib.vgui.Notify`](#teralibvguinotify-data---teralibvguiremovenotification-title): выезжает в правом нижнем углу, слева иконка или аватар, внизу полоса — оставшееся время, доля прогресса или бегущая полоса. `type` красит полоску слева и полосу внизу. Наведение курсора ставит таймер на паузу. Звук `teralib/notify.mp3` |

### `TeraLib.notify.Kill( [target,] id )`

Убирает уведомление-прогресс с id `id`. Работает для обоих стилей.

### `TeraLib.vgui.Notify( data )` / `TeraLib.vgui.RemoveNotification( title )`

Реализация `STYLE_TERALIB` (только клиент), перенесённая из `client/vgui.lua` старых версий. `TeraLib.Notify` со `STYLE_TERALIB` вызывает её сам: `progress` → `title`, `length` → `delay`, прогресс без `length` → `noTimer`. Напрямую можно вызывать с уже готовым текстом:

| Ключ | Тип | Описание |
|---|---|---|
| `text` | `string` | Текст. `{timeleft}` в нём заменяется на число секунд до закрытия (только у уведомлений с таймером, у `noTimer` остаётся как есть) |
| `title` | `any` | Ключ уведомления. Пока уведомление с этим `title` на экране, повторный вызов обновляет его на месте: текст, таймер, полосу и фон, без анимации и звука (иконка и аватар остаются прежними). `RemoveNotification( title )` убирает его |
| `delay` | `number` | Время на экране (по умолчанию `5`), полоса внизу заполняется за это время |
| `noTimer` | `boolean` | Висит до `RemoveNotification`, внизу бегущая полоса |
| `fraction` | `number` | Фиксированное заполнение полосы `0..1` |
| `type` | `number` | `TeraLib.notify.TYPE_*`: цвет полоски слева и полосы внизу из темы — `notifyError`, `notifyHint`, `notifyUndo`, `notifyCleanup`, обычное — `accent` |
| `color` | `Color` | Фон, цвет текста инвертируется от него |
| `icon` | `string` \| `IMaterial` | Иконка слева |
| `avatar` | `Player` \| `string` | Аватар игрока или SteamID64, если нет `icon` |
| `onClick` | `function` \| `string` | Вызывается по клику, затем уведомление уезжает. Строка — глобальный путь к функции (`'MyAddon.OpenMenu'`) |
| `clickArgs` | `table` | Аргументы для `onClick` |
| `sound` | `string` \| `false` | Свой звук вместо `teralib/notify.mp3`, `false` — без звука |

`{timeleft}` работает и через `TeraLib.Notify`: `TeraLib.lang.Format` оставляет его нетронутым, так что его можно писать в переводах и отправлять с сервера, например `{ 'Рестарт через {timeleft} сек' }`. Имя `timeleft` зарезервировано — не используйте его как именованный аргумент.

Уведомления, пришедшие до фазы `vgui` (тема и расположение загружаются из БД асинхронно на `InitPostEntity`), ставятся в очередь и показываются, как только GUI готов. `RemoveNotification` убирает уведомление и из очереди.

Пока курсор над уведомлением (с открытым C-меню), его таймер стоит на паузе: полоса и `{timeleft}` не двигаются. Клик по уведомлению вызывает `onClick` и убирает уведомление.

Расположение выбирает игрок в «Внешнем виде» (`appearance.notifyLayout`):

| Режим | Вид |
|---|---|
| `TeraLib.notify.LAYOUT_BOTTOM` | Как в Steam: стопка у нижнего края экрана с 75% ширины, растёт вверх, уведомление выезжает снизу |
| `TeraLib.notify.LAYOUT_SIDE` | У правого края, низ стопки на 80% высоты экрана. Сначала раздвигается место, затем карточка целиком въезжает справа с проявлением; уходит в обратном порядке |
| `TeraLib.notify.LAYOUT_CENTER` | Как `LAYOUT_SIDE`, но стопка центрирована по вертикали, новые уведомления встают над старыми, стопка плавно перецентрируется |

Ширина стопки — 22% экрана. Высота каждого уведомления подгоняется под перенесённый текст (не меньше иконки 40 px при 1080p), полоса внизу — 10 px, между соседними уведомлениями — разделитель 2 px цвета `surface`, сам контейнер прозрачный. Анимацией и раскладкой управляет только контейнер, один раз за кадр и целыми пикселями, поэтому стопка не дёргается и между уведомлениями нет зазоров. Регистрируется в `TeraLib.vgui.windows` и пересоздаётся после перезагрузки GUI.

### Net-сообщения

`TeraLib.notify.Chat`, `TeraLib.notify.Notify`, `TeraLib.notify.Kill` — регистрируются модулем.

---

## Util

Таблица: `TeraLib.util`. Файл: `lua/teralib/client/util.lua` (только клиент).

Размеры задаются относительно базового разрешения 1920×1080.

| Имя | Описание |
|---|---|
| `TeraLib.util.ScrW( width )` | Пересчёт ширины из 1920 в текущее разрешение |
| `TeraLib.util.ScrH( height )` | Пересчёт высоты из 1080 в текущее разрешение |
| `TeraLib.util.centerX`, `centerY` | Центр экрана |
| `TeraLib.util.WrapText( text, maxWidth, font )` | Разбивает текст на строки по ширине. Учитывает `\n`. Ширины слов кэшируются по шрифту. Возвращает массив строк |
| `TeraLib.util.ClearWrapCache( [font] )` | Сбрасывает кэш ширин слов для шрифта или целиком |
| `TeraLib.util.InvertColor( color )` | Возвращает инвертированный цвет (без альфы) |
| `TeraLib.util.HoverColor( color )` | Цвет при наведении для элемента любого цвета: `color`, сдвинутый так же, как `buttonHover` темы сдвинут от `button` (альфа сохраняется). Обычная кнопка получает ровно `buttonHover`, покрашенные и выбранные элементы сохраняют свой оттенок. Используется всеми компонентами, у которых цвет наведения не задан явно |
| Фаза `util` | Модуль загружен — `TeraLib.OnReady( 'util', id, fn )` |

При смене разрешения (`OnScreenSizeChanged`) значения пересчитываются и вызывается хук `TeraLib.vgui.Reload`.

---

## Draw

Расширение стандартного `draw.*`. Файл: `lua/teralib/client/draw.lua`.

### `draw.DrawCalculatedMultilineText( lines, font, x, y, color, gap, xAlign )`

Отрисовывает уже разбитый на строки массив текста.

| Параметр | Тип | По умолчанию | Описание |
|---|---|---|---|
| `lines` | `table` | — | Массив строк (например, результат `TeraLib.util.WrapText`) |
| `font` | `string` | `TeraLib.vgui.DEFAULT_FONT` | Шрифт |
| `x` | `number` | — | X-позиция |
| `y` | `number` | — | Y-позиция начала первой строки |
| `color` | `Color` | `appearance.text` | Цвет текста |
| `gap` | `number` | `FontHeight * 1.2` | Вертикальный шаг между строками |
| `xAlign` | `number` | `TEXT_ALIGN_LEFT` | Выравнивание: `TEXT_ALIGN_LEFT`, `TEXT_ALIGN_CENTER`, `TEXT_ALIGN_RIGHT` |

> Перенос строк — дорогая операция. В `Paint` считайте `lines` один раз и пересчитывайте только при изменении размера.

---

### `draw.DrawMultilineText( text, font, x, y, maxWidth, color, gap, xAlign )`

Переносит текст по `maxWidth` через `TeraLib.util.WrapText` и вызывает `DrawCalculatedMultilineText`. Параметры те же, плюс `text` (исходная строка) и `maxWidth` (максимальная ширина строки в пикселях).

---

## VGUI

### Общая концепция

Все компоненты создаются через `vgui.Create( 'TeraLib...' )` или через враппер `TeraLib.vgui.*( data )`.
Каждый компонент принимает единую таблицу `data` в методе `SetupFromData( data )`.

> **Рекомендуется** создавать элементы через враппер `TeraLib.vgui.*( data )`. Он создаёт панель с родителем `data.parent`, вызывает `SetupFromData` и возвращает готовый объект.

Общие поля раскладки `dockMargin`, `dock`, `dockPadding`, `size` и `pos` разбирает `TeraLib.vgui.ApplyBaseData( panel, data )`. Её вызывают все компоненты, кроме `TeraLibWindow` и `TeraLibPropertySheetVertical`, у которых `size`/`pos` обрабатываются особым образом. Функцию можно использовать и в собственных компонентах:

```lua
function PANEL:SetupFromData( data )
	TeraLib.vgui.ApplyBaseData( self, data )
	-- собственные поля компонента
end
```

Файлы: `lua/teralib/client/vgui.lua`, `lua/teralib/client/vgui/`.

Шрифт по умолчанию: `TeraLib.vgui.DEFAULT_FONT` = `'TeraLibResizableFont'` (системный Arial, на Linux — совместимый по размерам Liberation Sans; 18px относительно 1080p; `extended` включён для кириллицы).

---

### Тема — `TeraLib.vgui.appearance`

Цвета темы хранятся в `TeraLib.vgui.appearance` и загружаются из БД асинхронно перед созданием GUI.
Настройки хранятся во встроенном экземпляре SQLite (`TeraLib.db:Get( 'SQLite' )`, на клиенте это `cl.db`), в таблице `teralib_themes`: по строке на каждую пользовательскую тему и строка текущей темы с пустым `name`. Колонки — ключи темы: цвета в виде `"r g b a"`, стили числами. Колонки новых ключей добавляются автоматически, `NULL` заменяется значением темы «Sublime Text 3».

Если в `DATA` лежит `teralib_settings.json` прошлых версий, `ReloadColors` переносит из него текущую и пользовательские темы в таблицу (старые имена ключей переименовываются) и удаляет файл.

| Поле | Тип | Описание |
|---|---|---|
| `background` | `Color` | Фон окна и страниц |
| `surface` | `Color` | Поверхность: заголовок окна, сайдбар, канвас вкладок, ComboBox, строки ListView |
| `surfaceAlt` | `Color` | Альтернативная поверхность: шапка и чётные строки ListView |
| `text` | `Color` | Текст всех компонентов: Label, кнопки, ListView, ComboBox, TextEntry, уведомления, многострочный текст. Если компоненту задан свой фон (`color`), его текст — инверсия этого фона |
| `button` | `Color` | Цвет кнопки |
| `buttonHover` | `Color` | Цвет кнопки при наведении. Его сдвиг от `button` задаёт подсветку всех элементов, см. `TeraLib.util.HoverColor` |
| `accent` | `Color` | Акцент: анимация кнопок, позиция прокрутки |
| `active` | `Color` | Цвет активного/выбранного элемента |
| `scrollTrack` | `Color` | Дорожка полосы прокрутки |
| `scrollGrip` | `Color` | Ползунок полосы прокрутки |
| `switchOn` | `Color` | Включённый переключатель |
| `switchOff` | `Color` | Выключенный переключатель |
| `anim` | `number` | Анимация окна по умолчанию (`ZEROTOFULL`, `SHUTTER`, `TVLIKE`) |
| `notifyError`, `notifyHint`, `notifyUndo`, `notifyCleanup` | `Color` | Цвета полоски слева и полосы уведомлений `STYLE_TERALIB` по типу. Обычное уведомление использует `accent` |
| `fillStyle` | `number` | Стиль заполнения полос: `FILL_SOLID` или `FILL_BLOCKS` (по умолчанию). Сохраняется вместе с цветами |
| `buttonStyle` | `number` | Стиль кнопок: `BASIC` (заливка, по умолчанию) или `TRANSPARENT` (контур). Действует на кнопки без явного `noBgColor` и `type`. Сохраняется вместе с цветами |
| `notifyLayout` | `number` | Расположение и анимация уведомлений `STYLE_TERALIB`: `TeraLib.notify.LAYOUT_BOTTOM`, `LAYOUT_SIDE` или `LAYOUT_CENTER` (по умолчанию). Сохраняется вместе с цветами |
| `presetData` | `table` | `presets` — пользовательские темы `{ [имя] = тема }` |
| `basicPresetData` | `table` | Встроенные темы (сейчас — «Sublime Text 3», она же задаёт все значения по умолчанию: цвета и стили) |

---

### `TeraLib.vgui.SaveColors( colors [, callback] )`

Применяет цвета темы сразу и сохраняет их вместе с пользовательскими темами в таблицу `teralib_themes` одной транзакцией. `colors` — таблица `{ [ключ темы] = Color }`, отсутствующие ключи сохраняют текущие значения. `callback( results, err )` вызывается после сохранения.

```lua
TeraLib.vgui.SaveColors( { background = Color( 30, 30, 30 ), accent = Color( 0, 150, 255 ) } )
```

---

### `TeraLib.vgui.ReloadColors( [callback] )`

Асинхронно загружает текущую тему и пользовательские темы из таблицы `teralib_themes`. Перед этим создаёт таблицу или добавляет недостающие колонки и переносит `teralib_settings.json`, если он есть (файл удаляется только после успешной транзакции). Значения, которых нет в таблице (`NULL`), берутся из темы «Sublime Text 3». `callback()` вызывается, когда цвета применены.

---

### Глобальные переменные анимации (обновляются каждый кадр)

| Поле | Диапазон | Описание |
|---|---|---|
| `TeraLib.vgui.lastFrameTime` | `number` | Время последнего кадра (`FrameTime()`) |
| `TeraLib.vgui.second` | `0..1` | Нормализованное время внутри текущей секунды |
| `TeraLib.vgui.sineWave` | `-1..1` | Синусоида с периодом 1 секунда |
| `TeraLib.vgui.pulseWave` | `0..1` | Абсолютный синус — «пульс» с периодом 1 секунда |

---

### Окно настроек

Создаётся при загрузке GUI. Файл: `lua/teralib/client/ui/settings.lua`. Встроенные вкладки: «О TeraLib» и «Внешний вид» (редактор цветов темы; «Применить визуальную схему» сохраняет цвета и стили и перезагружает GUI). Темы хранят не только цвета, но и стили (`fillStyle`, `buttonStyle`, `notifyLayout`): «Загрузить тему» подставляет и то, и другое, в старых темах без стилей остаются текущие значения. Справа от колорпикера — живой предпросмотр: кнопки, тумблеры, прокрутка и таблица, нарисованные редактируемыми, ещё не применёнными цветами. Список слева разбит на разделы «Основные цвета», «Кнопки» (переключатели «Блочное заполнение» и «Контурные кнопки») и «Уведомления» (выпадающий список расположения и цвета типов уведомлений): предпросмотр сразу показывает стиль, а сохраняется он вместе с цветами по «Применить визуальную схему». Стиль кнопок действует на все кнопки, у которых разработчик не задал `noBgColor` и `type` явно. Полоса уведомлений `STYLE_TERALIB` всегда с заливкой. В списке тем сначала встроенные, затем пользовательские, без заголовков. Встроенные темы только для чтения: их нельзя сохранить поверх или удалить, а новую тему нельзя назвать именем встроенной — вместо этого показывается уведомление-ошибка. Также доступно из меню «Desktop» (контекстное меню, C).

| Имя | Описание |
|---|---|
| `TeraLib.vgui.settings` | Workspace окна настроек |
| `TeraLib.vgui.settings:AddCategory( name, panel [, icon] )` | Добавить вкладку. `icon` — путь к материалу или `IMaterial` для кнопки вкладки |
| `TeraLib.vgui.settings:OpenPage( index )` | Открыть вкладку по индексу или названию |
| `TeraLib.vgui.ShowSettings( [page] )` | Показать окно на вкладке `page` — индекс или название (по умолчанию 1) |
| `TeraLib.vgui.SettingsWindow()` | Создать новое окно настроек (вызывается автоматически) |

Свои вкладки добавляются в фазе `vgui`:

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Settings', function()
	local panel = vgui.Create( 'DPanel' )
	TeraLib.vgui.settings:AddCategory( 'My addon', panel, 'icon16/plugin.png' )
end )
```

---

### Хуки и конкоманды VGUI

| Имя | Описание |
|---|---|
| Фаза `vgui` | GUI инициализирован (после `InitPostEntity` и при каждой перезагрузке) — `TeraLib.OnReady( 'vgui', id, fn )` |
| Хук `TeraLib.vgui.Reload` | Вызовите `hook.Run( 'TeraLib.vgui.Reload' [, callback] )` для перезагрузки GUI: перечитываются цвета, удаляются окна из `TeraLib.vgui.windows`, пересоздаётся окно настроек. Цвета читаются из БД асинхронно, поэтому GUI пересоздаётся через несколько кадров — код, которому нужен новый GUI, передавайте в `callback` |
| `TeraLib.vgui.windows` | Все созданные `TeraLibWindow` (регистрируются автоматически) — удаляются при перезагрузке GUI |
| `teralib_settings` | Конкоманда: открыть окно настроек |
| `teralib_reload_gui` | Конкоманда: перезагрузить GUI |

---

## Компоненты VGUI

---

### TeraLibLabel

**Базовый класс:** `DLabel`

**Враппер:** `TeraLib.vgui.Label( data )`

Текстовая метка с поддержкой `SetupFromData`.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `text` | `string` | Текст метки |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `font` | `string` | Шрифт |
| `alignment` | `number` | Выравнивание содержимого (1–9, раскладка нумпада) |
| `dock` | `number` | Режим стыковки (`FILL`, `TOP`, …) |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы стыковки |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |

---

### TeraLibImage

**Базовый класс:** `DImage`

**Враппер:** `TeraLib.vgui.Image( data )`

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `image` | `string` | Путь к текстуре (`'icon16/world.png'`) |
| `material` | `IMaterial` | Прямое присвоение материала (имеет приоритет над `image`) |

---

### TeraLibColorableButton

**Базовый класс:** `DLabel`

**Враппер:** `TeraLib.vgui.ColorableButton( data )`

Кнопка с настраиваемыми цветами, 2 типами отрисовки (заливка / контур) и 5 стилями анимации `fraction`.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `text` | `string` | Текст кнопки |
| `font` | `string` | Шрифт |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `alignment` | `number` | Выравнивание текста (по умолчанию `5` — по центру) |
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `buttonColor` | `Color` | Базовый цвет фона |
| `hoverColor` | `Color` | Цвет при наведении (по умолчанию `TeraLib.util.HoverColor( buttonColor )`). Выбранная кнопка (`select`) при наведении подсвечивается так же |
| `fractionColor` | `Color` | Цвет анимационного оверлея |
| `selectColor` | `Color` | Цвет состояния «выбрано» |
| `DoClick` | `function(self)` | Обработчик клика (звук проигрывается автоматически) |
| `disable` | `boolean` | Отключить кнопку (визуально затемняется, клик блокируется) |
| `noBgColor` | `boolean` | `true` — контур, `false` — заливка. Если не задан, кнопка берёт стиль из `buttonStyle` кнопки или темы |
| `buttonStyle` | `number` | `BASIC` или `TRANSPARENT` вместо стиля темы, когда `noBgColor` не задан |
| `fractionType` | `number 1..5` | Стиль анимации оверлея (см. ниже) |
| `fractionOnHover` | `boolean` | Анимировать fraction при наведении |
| `type` | `number` | `1` — заливка fraction, `>1` — контурная fraction. Если не задан, следует стилю кнопки |
| `think` | `function(self)` | Кастомный `Think` |
| `icon` | `string` \| `IMaterial` | Квадратная иконка слева (70% высоты кнопки), текст сдвигается вправо на высоту кнопки |
| `fillStyle` | `number` | `FILL_SOLID` или `FILL_BLOCKS` для `fractionType` 1 и 5, по умолчанию — из темы (`appearance.fillStyle`). Блоки: заполнение растёт целыми блоками, бегущая полоса превращается в «маркизу» из блоков, у контурных кнопок — пунктир по краям на той же сетке |

#### Стили анимации `fractionType`

| № | Описание |
|---|---|
| 1 | Слева направо |
| 2 | С краёв к центру |
| 3 | От центра к краям |
| 4 | Снизу вверх |
| 5 | Бегущая полоска |

#### `SetEnabled( enable: boolean )`

Включает или отключает кнопку. При отключении клик блокируется, цвета затемняются; при включении восстанавливаются исходные цвет и обработчик клика.

#### `SetIcon( icon )`

Устанавливает иконку: путь к материалу (`'icon16/cog.png'`) или `IMaterial`. `nil` убирает иконку и сдвиг текста.

---

### TeraLibSwitch

**Базовый класс:** `TeraLibColorableButton`

**Враппер:** `TeraLib.vgui.Switch( data )`

Тумблер с анимацией ползунка и 6 визуальными стилями.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `type` | `number 1..6` | Визуальный стиль (см. ниже) |
| `height` | `number` | Высота тумблера; ширина вычисляется автоматически |
| `active` | `boolean` | Начальное состояние |
| `activeColor` | `Color` | Цвет в активном состоянии |
| `inactiveColor` | `Color` | Цвет в неактивном состоянии |
| `buttonColor` | `Color` | Цвет ползунка |
| `color` | `Color` | Фоновый цвет (для типов 4 и 6) |
| `noBgColor` | `boolean` | Использовать `buttonHover`/`surface` вместо `switchOn`/`switchOff` |
| `OnToggle` | `function(self, active)` | Колбэк при переключении |

Остальные ключи передаются в `SetupFromData` ColorableButton, кроме `size` (вычисляется из `height`) и `DoClick` (клик переключает состояние).

#### Стили `type`

| № | Описание |
|---|---|
| 1 | Квадрат без ползунка |
| 2 | Скруглённый прямоугольник без ползунка |
| 3 | Квадрат с квадратным ползунком |
| 4 | Квадрат с двойным квадратным ползунком |
| 5 | Скруглённый с круглым ползунком |
| 6 | Скруглённый с двойным круглым ползунком |

---

### TeraLibScrollPanel

**Базовый класс:** `DScrollPanel`

**Враппер:** `TeraLib.vgui.ScrollPanel( data )`

Панель прокрутки с кастомной отрисовкой скроллбара.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы (правый автоматически резервируется под скроллбар) |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `lineBkgColor` | `Color` | Фон дорожки скроллбара |
| `buttonColor` | `Color` | Цвет кнопок вверх/вниз |
| `buttonHoverColor` | `Color` | Цвет кнопок при наведении (по умолчанию `TeraLib.util.HoverColor( buttonColor )`). Ползунок при наведении тоже подсвечивается |
| `gripColor` | `Color` | Цвет ручки скроллбара |
| `fractionColor` | `Color` | Цвет индикатора позиции (`showPos`) |
| `showPos` | `boolean` | Рисовать заливку на дорожке, отражающую позицию скролла |

#### `TeraLib.vgui.StyleScrollbar( scrollbar [, colors] )`

Применяет оформление TeraLib к вертикальному скроллбару (`DVScrollBar`). Используется ScrollPanel и ListView, подходит и для скроллбаров стандартных панелей. `colors` — необязательная таблица `{ track, button, buttonHover, grip }`, отсутствующие ключи берутся из темы, `buttonHover` без него считается через `TeraLib.util.HoverColor`.

```lua
TeraLib.vgui.StyleScrollbar( myScrollPanel:GetVBar() )
```

---

### TeraLibComboBox

**Базовый класс:** `DComboBox`

**Враппер:** `TeraLib.vgui.ComboBox( data )`

Выпадающий список с кастомной отрисовкой фона.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `sort` | `boolean` | Сортировать элементы |
| `color` | `Color` | Цвет фона, текст тогда — его инверсия (по умолчанию `text` темы) |
| `font` | `string` | Шрифт |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `options` | `table` | Массив `{name = '...', data = ...}` для заполнения |
| `OnSelect` | `function(self, index, value, data)` | Колбэк выбора элемента |

#### `AddChoices( choices: table )`

Добавляет несколько опций из массива `{name, data}`.

---

### TeraLibTextEntry

**Базовый класс:** `DTextEntry`

**Враппер:** `TeraLib.vgui.TextEntry( data )`

Поле ввода текста с поддержкой плейсхолдера и колбэка изменения.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `text` | `string` | Начальное значение |
| `placeholder` | `string` | Текст-подсказка |
| `font` | `string` | Шрифт |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `color` | `Color` | Фон (по умолчанию `surface` темы). Текст, курсор и плейсхолдер — `text` темы, при своём фоне — его инверсия. Выделение — `active` |
| `OnUpdate` | `function(self, value)` | Колбэк при изменении текста (вызывается на каждый символ) |

---

### TeraLibSlider

**Базовый класс:** `DSlider`

**Враппер:** `TeraLib.vgui.Slider( data )`

Горизонтальный ползунок цветов темы с двумя режимами:

- **Точный** — ручка встаёт только на позиции, каждая позиция — значение из таблицы трансляции `values`. Для значений `0, 1, 3` у ползунка три позиции, третья — это `3`. `integer = true` строит таблицу из всех целых от `min` до `max`. На каждой позиции рисуется засечка (если позиции не слишком частые).
- **Плавный** — любое значение от `min` до `max`, округлённое до `decimals` знаков, как у стандартных ползунков.

```lua
-- Точный: только разрешённые скины
TeraLib.vgui.Slider( { parent = panel, dock = TOP, values = { 0, 1, 3 }, value = 1, OnChange = function( self, value ) end } )

-- Плавный: громкость с двумя знаками
TeraLib.vgui.Slider( { parent = panel, dock = TOP, min = 0, max = 1, decimals = 2, value = 0.5, OnChange = function( self, value ) end } )
```

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `size`, `pos`, `dock`, `dockMargin`, `dockPadding` | | Общие поля `ApplyBaseData` |
| `values` | `table` | Точный режим: значения позиций по возрастанию (таблица трансляции) |
| `integer` | `boolean` | Точный режим по всем целым от `min` до `max` |
| `min` | `number` | Наименьшее значение (по умолчанию `0`) |
| `max` | `number` | Наибольшее значение (по умолчанию `1`) |
| `decimals` | `number` | Плавный режим: знаков после запятой, без него значение не округляется |
| `value` | `number` | Начальное значение, `OnChange` не вызывает |
| `trackColor` | `Color` | Дорожка (по умолчанию `scrollTrack` темы) |
| `notchColor` | `Color` | Засечки точного режима (по умолчанию `scrollGrip` темы) |
| `handleColor` | `Color` | Ручка (по умолчанию `button` темы), при наведении и перетаскивании — `TeraLib.util.HoverColor` от неё |
| `OnChange` | `function(self, value)` | Пользователь изменил значение |

#### Методы

| Метод | Описание |
|---|---|
| `SetValues( values )` | Переключить в точный режим по таблице `values`. С одним значением ползунок отключается |
| `SetRange( min, max [, decimals] )` | Переключить в плавный режим |
| `SetValue( value )` | Поставить значение без `OnChange`. В точном режиме значение не из таблицы ставит ручку на первую позицию |
| `GetValue()` | Текущее значение |

---

### TeraLibListView

**Базовый класс:** `DListView`

**Враппер:** `TeraLib.vgui.ListView( data )`

Таблица с кастомной отрисовкой заголовка, строк, выделения и скроллбара.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `font` | `string` | Шрифт ячеек и заголовков |
| `color` | `Color` | Фон панели, текст тогда — его инверсия (по умолчанию `text` темы) |
| `textColor` | `Color` | Цвет текста заголовка и ячеек, перекрывает инверсию от `color` |
| `headerColor` | `Color` | Фон заголовка (по умолчанию `surfaceAlt`) |
| `headerHoverColor` | `Color` | Фон заголовка при наведении (по умолчанию `TeraLib.util.HoverColor` от его цвета) |
| `lineColor` | `Color` | Цвет нечётных строк (по умолчанию `surface`) |
| `altLineColor` | `Color` | Цвет чётных строк (по умолчанию `surfaceAlt`) |
| `hoverColor` | `Color` | Цвет строки при наведении (по умолчанию `TeraLib.util.HoverColor` от цвета строки, так что подсвечиваются и выбранные строки) |
| `selectionColor` | `Color` | Цвет выбранной строки |
| `headerHeight` | `number` | Высота заголовка (в экранных пикселях) |
| `lineHeight` | `number` | Высота строки (в экранных пикселях) |
| `multiSelect` | `boolean` | Разрешить мульти-выбор |
| `sortable` | `boolean` | Разрешить сортировку по столбцу |
| `columns` | `table` | Массив столбцов: `string` или `{name, width}` |
| `lines` | `table` | Массив строк: каждая строка — массив значений |
| `OnRowSelected` | `function(self, lineId, line)` | Колбэк выбора строки |
| `OnRowRightClick` | `function(self, lineId, line)` | Колбэк ПКМ по строке |

#### Дополнительные методы

| Метод | Описание |
|---|---|
| `AddColumn( name [, position] )` | Добавить столбец с автоматической стилизацией |
| `AddColumns( columns )` | Добавить несколько столбцов |
| `AddLine( ... )` | Добавить строку с автоматической стилизацией |
| `AddLines( lines )` | Добавить несколько строк |

---

### TeraLibPropertySheetVertical

**Базовый класс:** `DPanel`

**Враппер:** `TeraLib.vgui.PropertySheetVertical( data )`

Вертикальная вкладочная панель: боковой список кнопок-вкладок + канвас контента.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `parent` | `Panel` | Родительская панель (используется для авто-размера) |
| `size` | `{x, y}` | Явный размер контента |
| `list` | `number` | Явная ширина бокового списка (наивысший приоритет) |
| `percent` | `number` | Ширина бокового списка как доля от общей ширины (применяется если `list` не задан) |

Без `list` и `percent` ширина списка подстраивается под самую длинную кнопку вкладки: текст, иконка и отступы, но не меньше 120 px при 1080p. Если кнопки не помещаются по высоте, добавляется ширина полосы прокрутки. Пересчитывается при каждом `SetSheets` и `AddSheets`, так что вкладки из других аддонов тоже не обрежутся.
| `listPos` | `number` | Сторона списка (`LEFT` или `RIGHT`) |
| `buttonSize` | `number` | Высота кнопок в списке |
| `color` | `Color` | Фон главной панели |
| `listColor` | `Color` | Фон панели списка |
| `canvasColor` | `Color` | Фон полосы заголовка канваса (по умолчанию `surface` темы) |
| `contentColor` | `Color` | Фон под заголовком, где лежат вкладки (по умолчанию `background` темы). Вкладкам не нужно рисовать свой фон |
| `selectColor` | `Color` | Цвет активной кнопки |

#### `SetSheets( buttons )`

Заменяет все вкладки новыми.

```lua
sheet:SetSheets( {
	{ text = 'Вкладка 1', tab = panel1, icon = 'icon16/cog.png' },
	{ text = 'Вкладка 2', tab = panel2 },
	defaultTab = 1
} )
```

`buttons.defaultTab` — индекс или текст вкладки, открываемой по умолчанию.

Элемент массива: `text`, `tab`, необязательные `icon` — иконка кнопки вкладки (как `icon` у `TeraLibColorableButton`) и `DoClick` — собственный обработчик клика вместо стандартного переключения вкладки.

#### `AddSheets( buttons )`

Добавляет вкладки к уже существующим (без удаления текущих). Формат элементов тот же, что у `SetSheets`, номера продолжают текущую нумерацию.

#### `OpenPage( index )`

Программно открывает вкладку по числовому индексу или текстовому ключу. Названия вкладок общие для всех аддонов: при добавлении вкладки с уже занятым названием в консоль выводится предупреждение, по названию открывается новая вкладка, а старая остаётся доступна только по индексу.

#### `SetTitle( text )`

Устанавливает текст заголовка в канвасе.

---

### TeraLibWindow

**Базовый класс:** `EditablePanel`

**Враппер:** `TeraLib.vgui.Window( data )` — возвращает **workspace**, не само окно

Окно верхнего уровня с заголовком, кнопкой закрытия, опциональным перетаскиванием и анимацией открытия/закрытия.

> **Важно:** враппер возвращает `workspace` — рабочую область окна. Вызовы `:Hide()`, `:Show()`, `:Remove()` на `workspace` управляют главным окном.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `size` | `{x, y}` | Размер окна |
| `pos` | `{x, y}` | Позиция |
| `center` | `boolean` | Центрировать на экране |
| `color` | `Color` | Цвет фона |
| `text` | `string` | Заголовок |
| `font` | `string` | Шрифт заголовка |
| `noUpperFrame` | `boolean` | Не создавать заголовочную полосу |
| `upperFrameColor` | `Color` | Цвет заголовочной полосы |
| `upperFrameHeight` | `number` | Высота заголовочной полосы |
| `isDraggable` | `boolean` | Разрешить перетаскивание за заголовок |
| `noPopup` | `boolean` | Не вызывать `MakePopup()` |
| `anim` | `number 1..3` | Анимация открытия/закрытия (см. ниже) |
| `animTime` | `number` | Длительность анимации в секундах (по умолчанию `0.6`) |
| `dontHide` | `boolean` | Показать окно сразу после создания (без анимации) |

#### Анимации `anim`

| № | Имя | Описание |
|---|---|---|
| 1 | `ZEROTOFULL` | Равномерное масштабирование от центра |
| 2 | `SHUTTER` | Сначала ширина, затем высота (как выключение телевизора) |
| 3 | `TVLIKE` | Открытие как `ZEROTOFULL`, закрытие как `SHUTTER` |

#### Методы

| Метод | Описание |
|---|---|
| `GetWorkspace()` | Возвращает рабочую область (куда помещается контент) |
| `GetOpenness()` | Возвращает `opennessX, opennessY` ∈ `[0..1]` |
| `SetOpenness( x, y )` | Принудительно задать прогресс анимации без перехода |
| `WindowShow()` | Запустить анимацию открытия |
| `WindowHide()` | Запустить анимацию закрытия |
| `HideNow()` | Мгновенно скрыть без анимации |
| `ShowNow()` | Мгновенно показать без анимации |

---

### TeraLibPoweredBy

**Базовый класс:** `DPanel`

**Враппер:** `TeraLib.vgui.PoweredBy( data )`

Брендинговая панель с логотипом, подписью «Powered by TeraLib» и кнопкой-ссылкой на Workshop.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `dock` | `number` | Режим стыковки (по умолчанию `BOTTOM`) |
| `dockMargin`, `dockPadding`, `size`, `pos` | | Общие поля `ApplyBaseData` |
| `background` | `Color` | Цвет фона |
| `font` | `string` | Шрифт подписи и кнопки |

---

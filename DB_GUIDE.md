
# TeraLib DB — usage guide

[Русская версия](#русская-версия)

The reference is in [API.md](API.md#db).

## Which database to use

| You need | Use |
|---|---|
| Server data of your addon | `TeraLib.db:GetDefaultDB()` |
| Client settings of a player | `TeraLib.db:Get( TeraLib.db.BUILTIN_SQLITE )` (`cl.db`) |
| A database of your own (another MySQL) | `TeraLib.db:New( config )` + `Register` |

`GetDefaultDB` returns the database the server owner registered as `DefaultDB` — for example, a MySQL shared by several servers — or the built-in SQLite. Your addon works with both without changes.

> `DefaultDB` is registered with `TeraLib.db:RegisterDefaultDB( db )` (see [API.md](API.md#shared-db--defaultdb)). **Registering it and moving the data are up to the developer:** TeraLib doesn't copy the tables from the built-in SQLite, after the switch the addons start with empty tables.

## Initializing on `InitPostEntity`

`DefaultDB` is registered by an autorun file of the server owner, which may run after yours. Take the database and load the data on `InitPostEntity`, when every autorun file has run:

```lua
local TABLE_NAME = 'my_addon_players'

local db

local function onLoaded( results, err )

	if err then return end

	for _, row in ipairs( results ) do
		MyAddon.money[ row.steamid ] = tonumber( row.money )
	end

end

hook.Add( 'InitPostEntity', 'MyAddon.LoadData', function()

	db = TeraLib.db:GetDefaultDB()
	db:MakeTable( TABLE_NAME, {
		{ name = 'steamid', type = 'VARCHAR', len = 32, primarykey = true },
		{ name = 'money', type = 'BIGINT', default = 0 },
	}, true )
	db:Query( 'SELECT steamid, money FROM ' .. TABLE_NAME, nil, onLoaded )

end )
```

Players can join before the database answers (a slow MySQL): send them the data once it's loaded, not only when they join.

## Queries

```lua
db:Query( 'UPDATE my_addon_players SET money = ? WHERE steamid = ?', { money, ply:SteamID() } )
```

- **Always pass values as `args`.** `BuildQuery` escapes strings, inserts numbers as is and turns `nil` into `NULL`. Never glue values from players into the query text.
- **Callbacks are asynchronous on every driver,** not earlier than the next frame. A player may be gone by then — check `IsValid( ply )`.
- **`err` is the second argument.** The error is logged already, `results` is `{}` then.
- **Columns with `NULL` are missing** from the result rows.
- **Convert numbers with `tonumber`:** `BIGINT` and `DECIMAL` can come as strings.

## Writing several rows

`QueryMany` runs one query for every argument set in one transaction — all or nothing:

```lua
db:QueryMany( 'INSERT INTO my_addon_items ( steamid, item ) VALUES ( ?, ? )', {
	{ sid, 'weapon_crowbar' },
	{ sid, 'weapon_pistol' },
} )
```

For different queries build a transaction:

```lua
local tr = db:CreateTransaction()
tr:AddQuery( 'UPDATE my_addon_players SET money = money - ? WHERE steamid = ?', { price, buyer } )
tr:AddQuery( 'INSERT INTO my_addon_items ( steamid, item ) VALUES ( ?, ? )', { buyer, item } )
tr:Start( function( results, err )
	if err then return end -- Nothing was applied
end )
```

## Unreliable connections

`KAQuery` retries a query on a lost connection, a deadlock and other temporary MySQL errors (up to 5 times). Use it for writes that must not be lost; on SQLite it's the same as `Query`.

## Don't

- **`QuerySync`** blocks the server until the database answers. It prints a warning once per call site.
- **Queries before `Connect()` or after `Disconnect()`** raise a Lua error. The built-in SQLite is always connected, a registered `DefaultDB` is connected by the server owner (see [API.md](API.md#shared-db--defaultdb)).
- **Types that only one driver has.** `MakeTable` converts the common types through `TeraLib.db.dataTypes`, `len` and `autoincrement` are MySQL only. Use `TEXT`/`VARCHAR`, `INT`/`BIGINT`, `REAL` and the table works on both drivers.
- **A signed `TINYINT` for values up to 255.** On MySQL it holds −128…127, use `SMALLINT` or `unsigned = true`.

## Data of a player on the client

The client always has its own SQLite, `cl.db`. TeraLib keeps the themes there, your addon can keep client settings:

```lua
local clientDB = TeraLib.db:Get( TeraLib.db.BUILTIN_SQLITE )
clientDB:MakeTable( 'my_addon_settings', { { name = 'key', type = 'TEXT', primarykey = true }, { name = 'value', type = 'TEXT', nullable = true } }, true )
```

---

# Русская версия

Справочник — в [API.md](API.md#db-1).

## Какую БД использовать

| Нужно | Используйте |
|---|---|
| Серверные данные аддона | `TeraLib.db:GetDefaultDB()` |
| Клиентские настройки игрока | `TeraLib.db:Get( TeraLib.db.BUILTIN_SQLITE )` (`cl.db`) |
| Своя отдельная БД (другой MySQL) | `TeraLib.db:New( config )` + `Register` |

`GetDefaultDB` возвращает БД, которую владелец сервера зарегистрировал как `DefaultDB` — например, общий MySQL на несколько серверов, — или встроенный SQLite. Ваш аддон работает с обеими без изменений.

> `DefaultDB` регистрируется через `TeraLib.db:RegisterDefaultDB( db )` (см. [API.md](API.md#общая-бд--defaultdb)). **Регистрация и перенос данных лежат на разработчике:** TeraLib не копирует таблицы из встроенного SQLite, после переключения аддоны начинают с пустыми таблицами.

## Инициализация на `InitPostEntity`

`DefaultDB` регистрирует autorun-файл владельца сервера, и он может выполниться после вашего. Берите БД и загружайте данные на `InitPostEntity`, когда выполнены все autorun-файлы:

```lua
local TABLE_NAME = 'my_addon_players'

local db

local function onLoaded( results, err )

	if err then return end

	for _, row in ipairs( results ) do
		MyAddon.money[ row.steamid ] = tonumber( row.money )
	end

end

hook.Add( 'InitPostEntity', 'MyAddon.LoadData', function()

	db = TeraLib.db:GetDefaultDB()
	db:MakeTable( TABLE_NAME, {
		{ name = 'steamid', type = 'VARCHAR', len = 32, primarykey = true },
		{ name = 'money', type = 'BIGINT', default = 0 },
	}, true )
	db:Query( 'SELECT steamid, money FROM ' .. TABLE_NAME, nil, onLoaded )

end )
```

Игроки могут зайти раньше, чем ответит БД (медленный MySQL): отправляйте им данные и после загрузки, а не только при входе.

## Запросы

```lua
db:Query( 'UPDATE my_addon_players SET money = ? WHERE steamid = ?', { money, ply:SteamID() } )
```

- **Всегда передавайте значения через `args`.** `BuildQuery` экранирует строки, вставляет числа как есть и превращает `nil` в `NULL`. Никогда не склеивайте значения от игроков с текстом запроса.
- **Колбэки асинхронные на всех драйверах,** не раньше следующего кадра. Игрока к этому моменту может уже не быть — проверяйте `IsValid( ply )`.
- **`err` — второй аргумент.** Ошибка уже записана в лог, `results` в этом случае `{}`.
- **Колонок со значением `NULL` в строках результата нет.**
- **Приводите числа через `tonumber`:** `BIGINT` и `DECIMAL` могут прийти строками.

## Запись нескольких строк

`QueryMany` выполняет один запрос для каждого набора аргументов в одной транзакции — всё или ничего:

```lua
db:QueryMany( 'INSERT INTO my_addon_items ( steamid, item ) VALUES ( ?, ? )', {
	{ sid, 'weapon_crowbar' },
	{ sid, 'weapon_pistol' },
} )
```

Для разных запросов соберите транзакцию:

```lua
local tr = db:CreateTransaction()
tr:AddQuery( 'UPDATE my_addon_players SET money = money - ? WHERE steamid = ?', { price, buyer } )
tr:AddQuery( 'INSERT INTO my_addon_items ( steamid, item ) VALUES ( ?, ? )', { buyer, item } )
tr:Start( function( results, err )
	if err then return end -- Ничего не применилось
end )
```

## Ненадёжное соединение

`KAQuery` повторяет запрос при обрыве соединения, дедлоке и других временных ошибках MySQL (до 5 раз). Используйте его для записей, которые нельзя потерять; на SQLite он работает как `Query`.

## Чего не делать

- **`QuerySync`** блокирует сервер до ответа БД. Он один раз на каждое место вызова пишет предупреждение.
- **Запросы до `Connect()` или после `Disconnect()`** вызывают Lua-ошибку. Встроенный SQLite подключён всегда, зарегистрированную `DefaultDB` подключает владелец сервера (см. [API.md](API.md#общая-бд--defaultdb)).
- **Типы, которые есть только у одного драйвера.** `MakeTable` преобразует общие типы через `TeraLib.db.dataTypes`, `len` и `autoincrement` работают только на MySQL. Используйте `TEXT`/`VARCHAR`, `INT`/`BIGINT`, `REAL` — и таблица будет работать на обоих драйверах.
- **Знаковый `TINYINT` для значений до 255.** В MySQL он вмещает −128…127, используйте `SMALLINT` или `unsigned = true`.

## Данные игрока на клиенте

У клиента всегда есть свой SQLite — `cl.db`. TeraLib хранит там темы, ваш аддон может хранить клиентские настройки:

```lua
local clientDB = TeraLib.db:Get( TeraLib.db.BUILTIN_SQLITE )
clientDB:MakeTable( 'my_addon_settings', { { name = 'key', type = 'TEXT', primarykey = true }, { name = 'value', type = 'TEXT', nullable = true } }, true )
```

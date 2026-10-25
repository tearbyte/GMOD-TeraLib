
# TeraLib Net and PlayerInit — usage guide

[Русская версия](#русская-версия)

The reference is in [API.md](API.md#net) and [API.md](API.md#playerinit).

## Sending to a group of players

`TeraLib.net.SendTo( target )` replaces `net.Send`/`net.Broadcast` and takes any kind of receivers:

```lua
net.Start( 'MyAddon.Report' )
net.WriteString( text )

TeraLib.net.SendTo() -- everyone
TeraLib.net.SendTo( ply ) -- one player
TeraLib.net.SendTo( { ply1, ply2 } ) -- a list
TeraLib.net.SendTo( function( p ) return p:IsAdmin() end ) -- a filter
```

A function that sends a message can take the target the same way and pass it on — that's what `TeraLib.Notify` and `TeraLib.Chat` do on the server:

```lua
function MyAddon.SendStats( target )

	net.Start( 'MyAddon.Stats' )
	net.WriteUInt( MyAddon.kills, 16 )
	TeraLib.net.SendTo( target )

end
```

## When a player can receive messages

`PlayerInitialSpawn` runs before the client has loaded: messages sent there can be lost. Send the initial data on `TeraLib.PlayerFullyInitialized`:

```lua
hook.Add( 'TeraLib.PlayerFullyInitialized', 'MyAddon.SendData', function( ply )
	MyAddon.SendStats( ply )
end )
```

The client sends its "ready" message after `InitPostEntity`, the server runs the hook once per connection. A reconnect, `retry` of the listen server host included, runs it again.

## Receiving from clients

Everything that comes from a client can be forged. A message handler should:

1. **Check the rights on the server,** never trust a flag sent by the client.
2. **Check the sizes** of strings and counts before using them (a path, a name, a list length).
3. **Limit the rate:** a client can send a message every tick, and every handler run may query a database or broadcast data.

```lua
local MAX_NAME_LENGTH = 64
-- Requests per second, the rest are dropped
local RATE_LIMIT = 2
local RATE_WINDOW = 1

local rateWindows = setmetatable( {}, { __mode = 'k' } )

local function acceptRequest( ply )

	local now = SysTime()
	local window = rateWindows[ ply ]

	if not window or now - window.start >= RATE_WINDOW then
		rateWindows[ ply ] = { start = now, count = 1 }
		return true
	end

	window.count = window.count + 1
	return window.count <= RATE_LIMIT

end

net.Receive( 'MyAddon.Rename', function( _, ply )

	if not acceptRequest( ply ) then return end

	local name = net.ReadString()
	if #name > MAX_NAME_LENGTH or not ply:IsSuperAdmin() then return end

	MyAddon.Rename( name )

end )
```

A table with weak keys (`__mode = 'k'`) forgets players who left by itself.

## Sending big data

A net message is limited to 64 KB. Lists that grow with the server (models, items, players) can exceed it:

```lua
local data = util.Compress( util.TableToJSON( bigTable ) )
net.WriteUInt( #data, 32 )
net.WriteData( data, #data )
```

Mind that `util.JSONToTable` turns keys that look like numbers into numbers: for string keys like `'1'` use your own text format.

---

# Русская версия

Справочник — в [API.md](API.md#net-1) и [API.md](API.md#playerinit-1).

## Отправка группе игроков

`TeraLib.net.SendTo( target )` заменяет `net.Send`/`net.Broadcast` и принимает любых получателей:

```lua
net.Start( 'MyAddon.Report' )
net.WriteString( text )

TeraLib.net.SendTo() -- все
TeraLib.net.SendTo( ply ) -- один игрок
TeraLib.net.SendTo( { ply1, ply2 } ) -- список
TeraLib.net.SendTo( function( p ) return p:IsAdmin() end ) -- фильтр
```

Функция, которая отправляет сообщение, может так же принимать получателей и передавать их дальше — так делают `TeraLib.Notify` и `TeraLib.Chat` на сервере:

```lua
function MyAddon.SendStats( target )

	net.Start( 'MyAddon.Stats' )
	net.WriteUInt( MyAddon.kills, 16 )
	TeraLib.net.SendTo( target )

end
```

## Когда игрок может принимать сообщения

`PlayerInitialSpawn` срабатывает раньше, чем клиент загрузился: отправленные там сообщения могут потеряться. Отправляйте начальные данные на `TeraLib.PlayerFullyInitialized`:

```lua
hook.Add( 'TeraLib.PlayerFullyInitialized', 'MyAddon.SendData', function( ply )
	MyAddon.SendStats( ply )
end )
```

Клиент отправляет сообщение «готов» после `InitPostEntity`, сервер вызывает хук один раз на подключение. Перезаход, включая `retry` хоста listen-сервера, вызывает его снова.

## Приём от клиентов

Всё, что приходит от клиента, может быть подделано. Обработчик сообщения должен:

1. **Проверять права на сервере,** никогда не доверяя флагу от клиента.
2. **Проверять размеры** строк и количеств перед использованием (путь, имя, длина списка).
3. **Ограничивать частоту:** клиент может слать сообщение каждый тик, а каждый вызов обработчика может обращаться к БД или рассылать данные.

```lua
local MAX_NAME_LENGTH = 64
-- Запросов в секунду, остальные отбрасываются
local RATE_LIMIT = 2
local RATE_WINDOW = 1

local rateWindows = setmetatable( {}, { __mode = 'k' } )

local function acceptRequest( ply )

	local now = SysTime()
	local window = rateWindows[ ply ]

	if not window or now - window.start >= RATE_WINDOW then
		rateWindows[ ply ] = { start = now, count = 1 }
		return true
	end

	window.count = window.count + 1
	return window.count <= RATE_LIMIT

end

net.Receive( 'MyAddon.Rename', function( _, ply )

	if not acceptRequest( ply ) then return end

	local name = net.ReadString()
	if #name > MAX_NAME_LENGTH or not ply:IsSuperAdmin() then return end

	MyAddon.Rename( name )

end )
```

Таблица со слабыми ключами (`__mode = 'k'`) сама забывает вышедших игроков.

## Отправка больших данных

Net-сообщение ограничено 64 КБ. Списки, которые растут вместе с сервером (модели, предметы, игроки), могут его превысить:

```lua
local data = util.Compress( util.TableToJSON( bigTable ) )
net.WriteUInt( #data, 32 )
net.WriteData( data, #data )
```

Учтите, что `util.JSONToTable` превращает ключи, похожие на числа, в числа: для строковых ключей вроде `'1'` используйте свой текстовый формат.

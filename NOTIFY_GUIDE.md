
# TeraLib Notify — usage guide

[Русская версия](#русская-версия)

The reference is in [API.md](API.md#notify).

## Chat or notification

| You want | Use |
|---|---|
| A line in the chat: who did what, colors, nicknames | `TeraLib.Chat` |
| A short message on screen: an error, a hint, a result | `TeraLib.Notify` |
| Progress of a long operation | `TeraLib.Notify` with `progress` |

Both work on the client and on the server. On the server the first argument is the target — anything `TeraLib.net.SendTo` takes.

## Send keys, not texts

The text is translated on the client of the receiver, so send a phrase key and arguments, not a ready string:

```lua
-- server: every player reads it in their own language
TeraLib.Notify( ply, { 'MyAddon.Bought', itemName, price = 100 }, { type = TeraLib.notify.TYPE_HINT } )
```

The text format is the same as in `TeraLib.lang.Format`: a key, any string or `{ template, args... }` (see the [Lang guide](LANG_GUIDE.md)).

## Styles

- `STYLE_GMOD` (default) — the stock GMod notification. Fine for quick messages that should look native.
- `STYLE_TERALIB` — the TeraLib card in the theme colors: an icon or an avatar, a time bar, a click action, the layout chosen by the player.

Keep one data table per kind of message and reuse it, the notification doesn't change it:

```lua
-- shared
MyAddon.NOTIFY_ERROR = { type = TeraLib.notify.TYPE_ERROR, style = TeraLib.notify.STYLE_TERALIB }

-- server
TeraLib.Notify( ply, 'MyAddon.NoMoney', MyAddon.NOTIFY_ERROR )
```

## Progress

A notification with a `progress` id stays on screen and is updated in place by the next calls with the same id:

```lua
local ID = 'MyAddon.Upload'

TeraLib.Notify( { 'MyAddon.Uploading', 0 }, { progress = ID, fraction = 0, style = TeraLib.notify.STYLE_TERALIB } )
-- ...
TeraLib.Notify( { 'MyAddon.Uploading', 50 }, { progress = ID, fraction = 0.5, style = TeraLib.notify.STYLE_TERALIB } )
-- done
TeraLib.notify.Kill( ID )
```

Without `fraction` the bar is an endless running stripe — for operations of unknown length.

## Click actions from the server

A function can't be sent over the network, but its global path can:

```lua
-- client
function MyAddon.OpenShop() MyAddon.shop:Show() end

-- server
TeraLib.Notify( ply, 'MyAddon.NewItems', { style = TeraLib.notify.STYLE_TERALIB, onClick = 'MyAddon.OpenShop' } )
```

Clicks need a visible cursor: the player opens the context menu (C) to click a notification. Hovering pauses its timer.

## The time left

`{timeleft}` in a text of a `STYLE_TERALIB` notification is replaced with the seconds until it closes:

```lua
TeraLib.Notify( nil, { 'MyAddon.Restart' }, { style = TeraLib.notify.STYLE_TERALIB, length = 30 } )
-- MyAddon.Restart = 'Restart in {timeleft} s'
```

`timeleft` is reserved, don't use it as a named argument.

## Pitfalls

- **Early notifications wait.** A `STYLE_TERALIB` notification that comes before the GUI is ready (for example, right after spawning) is queued and shown when the theme is loaded.
- **Notification spam.** Every call is a card on screen and, on the server, a net message. Don't notify in hooks that run every tick, and don't answer every rejected request of a flooding client.
- **A custom `color`** makes the text the inversion of the background, pick a background that works with it.

---

# Русская версия

Справочник — в [API.md](API.md#notify-1).

## Чат или уведомление

| Нужно | Используйте |
|---|---|
| Строка в чате: кто что сделал, цвета, ники | `TeraLib.Chat` |
| Короткое сообщение на экране: ошибка, подсказка, результат | `TeraLib.Notify` |
| Прогресс долгой операции | `TeraLib.Notify` с `progress` |

Обе функции работают на клиенте и на сервере. На сервере первый аргумент — получатели, всё, что принимает `TeraLib.net.SendTo`.

## Отправляйте ключи, а не тексты

Текст переводится на клиенте получателя, поэтому отправляйте ключ фразы и аргументы, а не готовую строку:

```lua
-- сервер: каждый игрок прочитает на своём языке
TeraLib.Notify( ply, { 'MyAddon.Bought', itemName, price = 100 }, { type = TeraLib.notify.TYPE_HINT } )
```

Формат текста тот же, что у `TeraLib.lang.Format`: ключ, произвольная строка или `{ шаблон, аргументы... }` (см. [гайд по Lang](LANG_GUIDE.md#русская-версия)).

## Стили

- `STYLE_GMOD` (по умолчанию) — стандартное уведомление GMod. Подходит для быстрых сообщений, которые должны выглядеть привычно.
- `STYLE_TERALIB` — карточка TeraLib в цветах темы: иконка или аватар, полоса времени, действие по клику, расположение на выбор игрока.

Заведите одну таблицу параметров на каждый вид сообщений и переиспользуйте её, уведомление её не меняет:

```lua
-- shared
MyAddon.NOTIFY_ERROR = { type = TeraLib.notify.TYPE_ERROR, style = TeraLib.notify.STYLE_TERALIB }

-- server
TeraLib.Notify( ply, 'MyAddon.NoMoney', MyAddon.NOTIFY_ERROR )
```

## Прогресс

Уведомление с id `progress` остаётся на экране и обновляется на месте следующими вызовами с тем же id:

```lua
local ID = 'MyAddon.Upload'

TeraLib.Notify( { 'MyAddon.Uploading', 0 }, { progress = ID, fraction = 0, style = TeraLib.notify.STYLE_TERALIB } )
-- ...
TeraLib.Notify( { 'MyAddon.Uploading', 50 }, { progress = ID, fraction = 0.5, style = TeraLib.notify.STYLE_TERALIB } )
-- готово
TeraLib.notify.Kill( ID )
```

Без `fraction` полоса — бесконечная бегущая полоска, для операций неизвестной длительности.

## Действия по клику с сервера

Функцию по сети не передать, а её глобальный путь — можно:

```lua
-- client
function MyAddon.OpenShop() MyAddon.shop:Show() end

-- server
TeraLib.Notify( ply, 'MyAddon.NewItems', { style = TeraLib.notify.STYLE_TERALIB, onClick = 'MyAddon.OpenShop' } )
```

Для клика нужен видимый курсор: игрок открывает контекстное меню (C), чтобы нажать на уведомление. Наведение ставит его таймер на паузу.

## Оставшееся время

`{timeleft}` в тексте уведомления `STYLE_TERALIB` заменяется на число секунд до закрытия:

```lua
TeraLib.Notify( nil, { 'MyAddon.Restart' }, { style = TeraLib.notify.STYLE_TERALIB, length = 30 } )
-- MyAddon.Restart = 'Рестарт через {timeleft} сек'
```

`timeleft` зарезервировано, не используйте его как именованный аргумент.

## Подводные камни

- **Ранние уведомления ждут.** Уведомление `STYLE_TERALIB`, пришедшее до готовности GUI (например, сразу после спавна), ставится в очередь и показывается, когда загрузится тема.
- **Спам уведомлениями.** Каждый вызов — карточка на экране, а на сервере ещё и net-сообщение. Не показывайте уведомления в хуках, которые срабатывают каждый тик, и не отвечайте на каждый отклонённый запрос клиента, который спамит.
- **Свой `color`** делает текст инверсией фона, подбирайте фон, с которым она читается.


# TeraLib Lang — usage guide

[Русская версия](#русская-версия)

The reference is in [API.md](API.md#lang).

## Why not the stock `language.*`

- It works **on the server too**: the server can build a text for a player in the player's own language.
- Phrases are registered from Lua, no `resource/localization` files: they don't depend on the Workshop download reaching the client.
- `TeraLib.lang.Format` substitutes arguments, and every text of [Notify](NOTIFY_GUIDE.md) uses it.

## Registering phrases

Keep the phrases of an addon in one shared file and register them in a loop:

```lua
local PHRASES = {
	en = {
		[ 'MyAddon.Title' ] = 'My addon',
		[ 'MyAddon.Killed' ] = '{killer} killed {1}',
	},
	ru = {
		[ 'MyAddon.Title' ] = 'Мой аддон',
		[ 'MyAddon.Killed' ] = '{killer} убил {1}',
	},
}

for lang, phrases in pairs( PHRASES ) do

	for key, phrase in pairs( phrases ) do
		TeraLib.lang.Add( lang, key, phrase )
	end

end
```

- Prefix the keys with the addon name (`MyAddon.`): the key space is shared by every addon.
- Always add `en`: it's the fallback for every language without a translation.
- The built-in languages are `en`, `ru` and `uk`, any other `gmod_language` code works the same way.

## Getting a phrase

```lua
TeraLib.lang.GetPhrase( 'MyAddon.Title' ) -- current language
TeraLib.lang.GetPhrase( 'MyAddon.Title', 'ru' ) -- a given language
TeraLib.lang.GetPhrase( 'MyAddon.Title', ply ) -- server: the language of the player
```

A missing key falls back to `en`, then to the stock `language.GetPhrase` on the client, then to the key itself. So a raw string can be passed wherever a key is expected.

On the server `TeraLib.lang.cur` is always `'en'`: pass the player to get their language. The server learns it on connect, a language changed later reaches the server only after reconnecting.

## Templates

```lua
TeraLib.lang.Format( { 'MyAddon.Killed', victim:Nick(), killer = attacker:Nick() } )
```

- `{1}`, `{2}`… are the positional arguments after the template, `{name}` are the named ones.
- String arguments are inserted as is: a nickname that matches a key isn't translated.
- A table argument is resolved recursively — that's how a part of a text is translated too: `{ 'MyAddon.Killed', { 'MyAddon.Zombie' } }`.
- A placeholder without an argument stays in the text.

## The language changes

Changing `gmod_language` clears the phrase cache and runs `TeraLib.vgui.Reload`: the GUI is rebuilt and the `vgui` phase is reached again. Texts set once with `GetPhrase` in your panels get the new language only if the panels are built in the `vgui` phase (see the [VGUI guide](VGUI_GUIDE.md)).

## Pitfalls

- **Get phrases when you use them,** not at file load into locals: a local keeps the language of the moment.
- **Phrases for a window shown without TeraLib** (for example, "TeraLib is missing") can't use `TeraLib.lang` — keep them in the file and pick them by `gmod_language`.
- **Don't translate on the server what the client shows.** Send the key and the arguments (that's what `TeraLib.Notify` and `TeraLib.Chat` do), so every player sees the text in their own language.

---

# Русская версия

Справочник — в [API.md](API.md#lang-1).

## Почему не стандартный `language.*`

- Работает **и на сервере**: сервер может собрать текст для игрока на языке этого игрока.
- Фразы регистрируются из Lua, без файлов `resource/localization`: они не зависят от того, дошла ли до клиента загрузка из Workshop.
- `TeraLib.lang.Format` подставляет аргументы, и на нём построены все тексты [Notify](NOTIFY_GUIDE.md#русская-версия).

## Регистрация фраз

Держите фразы аддона в одном общем файле и регистрируйте их циклом:

```lua
local PHRASES = {
	en = {
		[ 'MyAddon.Title' ] = 'My addon',
		[ 'MyAddon.Killed' ] = '{killer} killed {1}',
	},
	ru = {
		[ 'MyAddon.Title' ] = 'Мой аддон',
		[ 'MyAddon.Killed' ] = '{killer} убил {1}',
	},
}

for lang, phrases in pairs( PHRASES ) do

	for key, phrase in pairs( phrases ) do
		TeraLib.lang.Add( lang, key, phrase )
	end

end
```

- Начинайте ключи с имени аддона (`MyAddon.`): пространство ключей общее для всех аддонов.
- Всегда добавляйте `en`: это запасной язык для всех языков без перевода.
- Встроенные языки — `en`, `ru` и `uk`, любой другой код `gmod_language` работает так же.

## Получение фразы

```lua
TeraLib.lang.GetPhrase( 'MyAddon.Title' ) -- текущий язык
TeraLib.lang.GetPhrase( 'MyAddon.Title', 'ru' ) -- заданный язык
TeraLib.lang.GetPhrase( 'MyAddon.Title', ply ) -- сервер: язык игрока
```

Отсутствующий ключ ищется в `en`, затем в стандартной `language.GetPhrase` на клиенте, затем возвращается сам ключ. Поэтому там, где ждут ключ, можно передать и обычную строку.

На сервере `TeraLib.lang.cur` всегда `'en'`: чтобы получить язык игрока, передавайте игрока. Сервер узнаёт язык при подключении, изменённый позже язык дойдёт до сервера только после перезахода.

## Шаблоны

```lua
TeraLib.lang.Format( { 'MyAddon.Killed', victim:Nick(), killer = attacker:Nick() } )
```

- `{1}`, `{2}`… — позиционные аргументы после шаблона, `{name}` — именованные.
- Строковые аргументы вставляются как есть: ник, совпавший с ключом, не переводится.
- Аргумент-таблица разбирается рекурсивно — так переводится и часть текста: `{ 'MyAddon.Killed', { 'MyAddon.Zombie' } }`.
- Плейсхолдер без аргумента остаётся в тексте.

## Смена языка

Смена `gmod_language` сбрасывает кэш фраз и вызывает `TeraLib.vgui.Reload`: GUI пересобирается, и фаза `vgui` достигается заново. Тексты, один раз выставленные через `GetPhrase` в ваших панелях, получат новый язык, только если панели строятся в фазе `vgui` (см. [гайд по VGUI](VGUI_GUIDE.md#русская-версия)).

## Подводные камни

- **Получайте фразы в момент использования,** а не при загрузке файла в локальные переменные: локальная переменная запомнит язык того момента.
- **Фразы окна, которое показывается без TeraLib** (например, «TeraLib не установлена»), не могут использовать `TeraLib.lang` — держите их в файле и выбирайте по `gmod_language`.
- **Не переводите на сервере то, что показывает клиент.** Отправляйте ключ и аргументы (так делают `TeraLib.Notify` и `TeraLib.Chat`), чтобы каждый игрок видел текст на своём языке.

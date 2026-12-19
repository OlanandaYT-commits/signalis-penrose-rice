# Плагины Penrose / Penrose plugins

Plugins add things to the shell: a widget in the bar or on the desktop (desktop widgets: see [widgets.md](widgets.md)). Anyone can write one, publish it in their own GitHub repository and ask for it to be listed in the market. The user sees the list under **logo menu → Плагины / Plugins** (or `qs -c penrose ipc call plugins toggle`) and installs with one click.

![market](plugins-market.png)

## Безопасность — прочитайте / Security, please read

Плагин — это QML-код, он работает с правами вашего пользователя. Это **не песочница**. Поэтому:

- ничего не ставится само: только по вашему клику (или команде `penrose-plugin install`);
- в списке у каждого плагина показаны **автор, репозиторий, коммит и права**; список маркета закреплён на конкретный коммит и **хэш содержимого** — если файлы в репозитории подменили, установка отказывается;
- плагин обязан объявить права в `plugin.json` (`run-commands`, `network`, `files`); если код использует `Process`, `XMLHttpRequest`, `FileView` и т. п. без объявления, установка отказывается. Это защита от ошибок, а не от злого умысла: не ставьте то, чему не доверяете;
- разрешены только файлы `.qml .js .json .svg .png .jpg .md .txt` и шрифты; ссылок и скриптов нет; лимит 200 файлов и 8 МБ;
- маркет принимает плагины только через pull request в `plugins/catalog.json`, где его читает человек.

A plugin is QML code and runs with your user's rights. It is **not a sandbox**. Nothing installs by itself; every plugin shows author, source, commit and rights before the click; the market list pins one commit and a content hash; undeclared use of commands, network or files is refused at install; only plain file types are allowed. Install only what you trust.

## Как сделать свой плагин / Make your own

1. Папка с двумя файлами:

```
my-plugin/
  plugin.json
  Main.qml
```

2. `plugin.json`:

```json
{
  "api": 1,
  "id": "my-plugin",
  "name": { "ru": "Мой плагин", "en": "My plugin" },
  "description": { "ru": "Что он делает.", "en": "What it does." },
  "version": "1.0.0",
  "author": "your-name",
  "homepage": "https://github.com/you/my-plugin",
  "type": "bar",
  "entry": "Main.qml",
  "permissions": []
}
```

- `id`: a–z, 0–9, дефис, 2–40 символов. `type`: `bar` (в панели) или `desktop` (на рабочем столе; тогда добавьте `"anchor": "top-left" | "top-right" | "bottom-left" | "bottom-right"`).
- `permissions`: `run-commands`, `network`, `files` — только то, что нужно.
- `name` и `description` — строка или `{ru, en}`.

3. `Main.qml` — обычный QML. Верхний элемент может объявить свойства, оболочка их заполнит:

| свойство | что внутри |
|---|---|
| `theme` | цвета и шрифты: `fg fgVariant textMuted primary error surface panel hover outline fontSans fontMono barHeight pixel motion` |
| `lang` | `"ru"` или `"en"` |
| `screenName` | имя экрана |
| `pluginDir` | папка плагина |

Размер задаёт `implicitWidth` (и `implicitHeight` для рабочего стола); высоту виджета панели ставит панель. **Модули оболочки не импортируются** (`import qs.…` запрещён), цвета берите из `theme`. Правила проекта: ничего не мигает и не вспыхивает, текст — `textFormat: Text.PlainText`, интерфейс на русском и английском. Примеры: [`plugins/examples/weather`](../plugins/examples/weather) (погода из Open-Meteo без ключей, права network/files/run-commands; город — клик по виджету), [`plugins/examples/uptime`](../plugins/examples/uptime) (панель, читает файл) и [`plugins/examples/desk-clock`](../plugins/examples/desk-clock) (рабочий стол, без прав).

### Настройки плагина / Plugin settings

Плагин может объявить свои настройки в `plugin.json`; они появятся в окне настроек Penrose, раздел **Плагины / Plugins**, а плагин получит значения в свойстве `settings` (`{ключ: значение}`), живьём. Значения хранятся в `~/.config/penrose/plugin-settings.json`. Типы: `text` (Enter сохраняет), `switch`, `choice` (`options: [{value, label}]`), `number` (`min`, `max`, `step`).

A plugin can declare settings in `plugin.json`. They appear in the Penrose settings window, section **Plugins**, and the plugin gets the values live in a `settings` property. Types: `text`, `switch`, `choice`, `number`.

```json
"settings": [
  { "key": "city", "type": "text", "default": "", "label": { "ru": "Город", "en": "City" }, "placeholder": "Moscow" },
  { "key": "units", "type": "choice", "default": "c", "label": { "ru": "Градусы", "en": "Units" },
    "options": [ { "value": "c", "label": "°C" }, { "value": "f", "label": "°F" } ] }
]
```

Поле для ввода внутри виджета панели работать не будет: у панели нет фокуса клавиатуры. Всё, что вводят, делайте через `settings`. / A text field inside a bar widget cannot work: the bar never takes keyboard focus. Use `settings` for anything typed.

4. Проверка и установка у себя:

```bash
penrose-plugin validate my-plugin        # те же проверки, что у маркета
penrose-plugin install-local my-plugin   # поставить из папки и включить
penrose-plugin remove my-plugin
```

После `install-local` правки в QML видны после перезапуска оболочки (`penrose-shell off && penrose-shell on`).

5. Опубликовать в маркете: выложите плагин в репозиторий GitHub, возьмите хэш `penrose-plugin hash my-plugin` и откройте pull request, добавив запись в [`plugins/catalog.json`](../plugins/catalog.json):

```json
{
  "id": "my-plugin",
  "name": { "ru": "Мой плагин", "en": "My plugin" },
  "description": { "ru": "…", "en": "…" },
  "version": "1.0.0",
  "author": "your-name",
  "type": "bar",
  "permissions": [],
  "repo": "you/my-plugin",
  "commit": "<40 hex: коммит, который проверяют>",
  "path": "",
  "sha256": "<вывод penrose-plugin hash>"
}
```

Запись должна совпадать с `plugin.json` (id, версия, тип, автор, права). Новая версия — новый коммит и хэш в новом pull request. `path` — подпапка в репозитории, если плагин лежит не в корне.

## Свой каталог / Your own market

`PENROSE_PLUGIN_CATALOG=https://…/catalog.json penrose-shell on` (или путь к локальному файлу) берёт список из другого места; формат тот же.

## Команды / Commands

`penrose-plugin list | catalog | install ID | install-local DIR | remove ID | enable ID | disable ID | validate DIR | hash DIR`. Папка плагинов: `~/.local/share/penrose/plugins/`, включённые: `~/.config/penrose/plugins.json`.

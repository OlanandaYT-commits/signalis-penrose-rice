# SIGNALIS Penrose

[English](README.md) · **Русский**

Оранжево-голубое оформление доступно отдельно в [порте SIGNALIS для Hyprland](https://github.com/OlanandaYT-commits/i3-signalis/tree/hyprland/port#readme). [Инструкция на русском](https://github.com/OlanandaYT-commits/i3-signalis/blob/hyprland/port/README.ru.md).

Неофициальное оформление рабочего стола Niri и Noctalia в духе SIGNALIS. В Penrose тёмно-зелёная палитра сочетается с красной рамкой фокуса, компактной верхней панелью и четырьмя именованными рабочими пространствами. Название взято от «Пенроуз-512», маленького двухместного разведкорабля из игры, а shell изображает его бортовой терминал ([как используется лор](docs/lore.md)).

![Русский профиль с лаунчером Penrose](docs/desktop-ru.png)

## Требования

Исходный профиль создавался на CachyOS с Niri 26.04 и Noctalia 5.5. Публичные профили проверены с Niri 26.04 и Noctalia 5.6.0. Для шрифтов как на скриншоте установите IBM Plex Sans и IBM Plex Mono. Kitty, Brave, Dolphin и VSCodium необязательны. Если используете другие приложения, измените соответствующие сочетания клавиш и закреплённые приложения в лаунчере.

## Установка

Запустите установщик из корня репозитория:

```bash
./install.sh                 # спросит язык: English или русский
./install.sh --lang ru --vscodium
./install.sh --dry-run       # показать изменения, ничего не меняя
```

Установщик проверяет Niri, Noctalia и шрифты IBM Plex и сохраняет ваши сочетания клавиш: если клавиша уже занята в `config.kdl`, Penrose её не трогает (с `--penrose-keys` клавиши Penrose заменят ваши). Все затронутые файлы он сохраняет в `~/.local/state/signalis-penrose/`, копирует профиль и добавляет `include "penrose.kdl"` в конец `config.kdl` (подключения в Niri позиционные, поэтому раскладка окон Penrose работает, только если строка стоит последней). Затем он запускает `niri validate` и `noctalia config validate` и при ошибке возвращает резервную копию. Чтобы сменить язык, запустите его снова с другим `--lang`.

Если установлен Quickshell (`qs`), установщик предложит и панель Penrose (бета) вместо панели Noctalia, подробнее в [quickshell/penrose](quickshell/penrose/README.md). С `--shell` он включит её без вопроса, с `--no-shell` пропустит. Уведомления показывает Penrose, а экран блокировки и лаунчер остаются от Noctalia, пока вы не выполните `penrose-shell noctalia off`: тогда их тоже берёт Penrose (`penrose-shell noctalia on` возвращает Noctalia).

Параметры, сохранённые через интерфейс Noctalia, могут перекрывать TOML. При необходимости выберите Penrose и нужный язык в настройках. Если язык интерфейса не обновился, выйдите из сессии и войдите снова.

### Горячие клавиши

Полный список открывает `Mod+Shift+/`. Основные:

| Клавиши | Действие |
| --- | --- |
| `Mod+Space`, `Mod+Tab`, `Mod+V` | Лаунчер, обзор, буфер обмена |
| `Mod+1–4`, `Mod+Ctrl+1–4` | Перейти на пространство, перенести туда колонку |
| `Mod+H/J/K/L` | Фокус влево, вниз, вверх, вправо |
| `Mod+Shift+H/L`, `Mod+Shift+J/K` | Сдвинуть колонку влево или вправо, окно вниз или вверх |
| Клавиши громкости, звука, микрофона, медиа и яркости | Управление через Noctalia с экранным индикатором |
| `Print`, `Ctrl+Print`, `Alt+Print` | Снимок области, экрана, активного окна |
| `Mod+Shift+S` | Заморозить экран и сделать снимок с пометками |
| `Mod+Alt+L` | Блокировка |

Панель скрывает пустые рабочие пространства. Niri всегда держит в конце одно лишнее безымянное пространство, и так оно больше не появляется на панели как «5». Чтобы всегда видеть все четыре названия, поставьте `hide_when_empty = false` в `noctalia/penrose.toml`.

### Ручная установка

1. Сделайте резервную копию каталогов конфигурации Niri и Noctalia, а также каталога состояния Noctalia (`${XDG_STATE_HOME:-$HOME/.local/state}/noctalia`).
2. Скопируйте конфигурацию:

   ```bash
   lang=ru
   cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
   install -Dm644 noctalia/palettes/Penrose.json "$cfg/noctalia/palettes/Penrose.json"
   install -Dm644 noctalia/penrose.toml "$cfg/noctalia/90-penrose.toml"
   install -Dm644 "noctalia/$lang.toml" "$cfg/noctalia/91-penrose-language.toml"
   install -Dm644 "niri/$lang.kdl" "$cfg/niri/penrose.kdl"
   ```
3. Добавьте `include "penrose.kdl"` один раз в конец `$cfg/niri/config.kdl`.
4. Выполните `niri validate -c "$cfg/niri/config.kdl"` и `noctalia config validate`, затем `noctalia msg config-reload`.

### Как менять профиль Niri

`niri/en.kdl` и `niri/ru.kdl` генерируются. Клавиши и раскладку окон меняйте в `niri/penrose.kdl.in`, названия пространств и подписи клавиш в `niri/lang/<язык>.txt`, затем запустите `tools/build-niri.sh`. Для нового языка достаточно нового файла строк (и `noctalia/<язык>.toml`).

### Тема VSCodium

Её ставит `./install.sh --vscodium`. Вручную: скопируйте `vscodium/` в `~/.vscode-oss/extensions/local.signalis-penrose-1.0.0/`. Перезапустите VSCodium и выберите **SIGNALIS — Penrose** через **Preferences: Color Theme**.

### Откат

Выполните `./install.sh --uninstall`. Он выключит и уберёт панель Penrose, если она была включена, уберёт строку подключения и файлы Penrose и вернёт файлы, которые заменила первая установка. Если меняли параметры через интерфейс Noctalia, остановите Noctalia и восстановите её каталог состояния.

## Цвета программ

Та же палитра для программ, а не только для панели: kitty, btop, приложения GTK 3/4, Qt (qt6ct) и KDE вроде Dolphin. `./install.sh --apps` (или `themes/apply.sh install`) добавляет цвета, а `--uninstall` возвращает ваши файлы настроек в точности как были. Перед изменением каждый файл копируется в `~/.local/state/signalis-penrose/apps/`. Ваши настройки остаются: добавляется только строка подключения или меняется параметр цвета. Файлы в `themes/` создаёт `tools/build-themes.py` из палитры. Для Qt задайте в сеансе `QT_QPA_PLATFORMTHEME=qt6ct`, для приложений GTK 4 с libadwaita цвета применятся после перезапуска.

## Участие ИИ и лицензия

Этот rice создан преимущественно с помощью ИИ. Вручную было написано примерно 3%.

Опубликованные код и конфигурация доступны под [лицензией MIT](LICENSE). Сведения об исходных проектах собраны в [CREDITS.md](CREDITS.md). Вид shell Penrose (общие поверхности с фасками, полосы заголовков, пиксельный режим по желанию) взял идеи из [angelOS](https://github.com/MixaDoDs/AngelOS-Dotfiles) автора MixaDoDs; код и картинки не копировали.

Лицензия MIT разрешает всем использовать, менять и распространять этот проект. Отдельно просим, но не требуем лицензией: не используйте его для вирусов, взлома без разрешения, мошенничества, слежки за людьми и другого вреда.

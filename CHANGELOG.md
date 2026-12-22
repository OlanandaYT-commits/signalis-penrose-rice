# Changelog / Список изменений

## 1.0.0

First release. / Первый выпуск.

### Русский

**Что входит**

- Своя оболочка Penrose на Quickshell для Niri: панель, лаунчер, экран блокировки, уведомления, история буфера обмена, снимки экрана, окно настроек и окно первого запуска.
- Список всех окон, режимы «фокус» и «игра», калькулятор и эмодзи в лаунчере, значок записи экрана.
- Обои (в том числе свои для каждого монитора и по времени суток), пять цветовых профилей, светлая и тёмная тема, цвета из обоев, виджеты на рабочем столе, плагины.
- Перенос настроек файлом и обновление одной командой `penrose-update` с проверкой и откатом.
- Цвета для kitty, btop, GTK, Qt, KDE и VSCodium, по желанию экран входа и заставка загрузки.
- Русский и английский язык.

**Исправлено перед выпуском**

- Без Noctalia установщик не ставил оболочку. Теперь ставит, и Penrose берёт на себя всё.
- Длинный список клавиш не помещался в экран: заголовок уезжал вверх. Теперь список прокручивается.
- Шпаргалке клавиш назначена `Mod+F1`, если эта клавиша свободна (раньше назначить надо было вручную).
- На панели было лишнее пустое рабочее пространство.
- Без Claude Code на панели висела пустая ячейка лимитов.
- Запрос лимитов Claude у Anthropic в новых установках выключен и включается галочкой в настройках. Где он уже работал, остаётся включённым.
- Имена сетей Wi-Fi с двоеточием показывались с лишними знаками; без NetworkManager на панели висел пустой значок Wi-Fi.
- Без Noctalia команды писали сообщения про неё и ждали её.
- Установщик предупреждает о второй панели (waybar) и о папке `~/.local/bin`, которой нет в `PATH`.

### English

**What is in it**

- The Penrose shell for Niri, written for Quickshell: bar, launcher, lock screen, notifications, clipboard history, screenshots, a settings window and a first-run window.
- A list of all windows, focus and game modes, a calculator and emoji in the launcher, a screen-recording sign.
- Wallpapers (per monitor and by time of day too), five colour profiles, light and dark theme, colours from the wallpaper, desktop widgets, plugins.
- Moving settings as a file, and one-command updates with `penrose-update`, with a health check and rollback.
- Colours for kitty, btop, GTK, Qt, KDE and VSCodium; optional login screen and boot splash.
- Russian and English.

**Fixed before the release**

- Without Noctalia the installer did not set up the shell. It does now, and Penrose takes over everything.
- A long list of keys did not fit the screen and its title went off the top. The list now scrolls.
- The key cheatsheet is bound to `Mod+F1` when that key is free (before, you had to bind it by hand).
- The bar showed one extra empty workspace.
- Without Claude Code the bar had an empty limits cell.
- Asking Anthropic for Claude limits is off in new installs and is switched on in settings. Where it already worked, it stays on.
- Wi-Fi names with a colon were shown with extra characters; without NetworkManager an empty Wi-Fi cell stayed on the bar.
- Without Noctalia the commands printed messages about it and waited for it.
- The installer warns about a second bar (waybar) and about `~/.local/bin` missing from `PATH`.

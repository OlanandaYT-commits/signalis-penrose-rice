# Пакет AUR: penrose-shell-git

> **Важно: это не проверено на Arch.** `makepkg`, `namcap` и названия пакетов в зависимостях
> (`quickshell`, `ttf-ibm-plex`, `noctalia-shell`) не проверялись, облако не Arch. Перед публикацией
> обязательно выполните `makepkg -si` (шаг 5 ниже).

Что это: рецепт, по которому Arch-системы ставят Penrose одной командой
`paru -S penrose-shell-git` (или `yay -S penrose-shell-git`).

Пакет кладёт файлы в `/usr/share/penrose-shell` и две команды в `/usr/bin`:
`penrose-install` (установщик, по-прежнему с резервной копией и откатом) и `penrose-shell`.
В домашней папке при установке пакета ничего не меняется: конфиги правятся только когда
вы сами запустите `penrose-install`.

Файлы: `penrose-shell-git/PKGBUILD`, `penrose-shell.install` (подсказка первого запуска),
`.SRCINFO` (список для AUR), `check.sh` (проверка без Arch).

## Как опубликовать в AUR (один раз, ~15 минут)

1. Зарегистрируйтесь на https://aur.archlinux.org/register (логин, почта, пароль).
2. Создайте ключ SSH, если нет: `ssh-keygen -t ed25519` (Enter на все вопросы), затем
   `cat ~/.ssh/id_ed25519.pub` и вставьте вывод в AUR: «My Account» -> «SSH Public Key».
3. Скачайте пустой репозиторий пакета:
   `git clone ssh://aur@aur.archlinux.org/penrose-shell-git.git`
   (напишет «empty repository», это нормально).
4. Скопируйте в эту папку три файла из `packaging/aur/penrose-shell-git/`:
   `PKGBUILD`, `penrose-shell.install`, `.SRCINFO`.
5. На Arch-машине зайдите в папку и проверьте сборку: `makepkg -si`
   (поставит пакет; если всё работает, идём дальше). Обновите `.SRCINFO`:
   `makepkg --printsrcinfo > .SRCINFO`
6. Отправьте:
   `git add PKGBUILD penrose-shell.install .SRCINFO && git commit -m "Initial import" && git push`
7. Готово: пакет виден на https://aur.archlinux.org/packages/penrose-shell-git
   Обновлять пакет не нужно: версия считается из git при каждой сборке.
   Если поменяются зависимости в PKGBUILD, повторите шаги 4-6.

## Что проверено, а что нет

Проверено в облаке (не Arch): синтаксис, `package()` в пустую папку, права, ссылки,
запуск установщика из `/usr/share`-копии в сухом режиме (`packaging/aur/check.sh`).
Не проверено (нужен Arch): `makepkg`, `namcap`, названия пакетов в зависимостях
(`quickshell`, `ttf-ibm-plex`, `noctalia-shell` могут называться иначе или быть в AUR),
настоящий запуск после установки. На шаге 5 `makepkg -si` и `namcap PKGBUILD *.pkg.tar.zst`
покажут, что поправить.

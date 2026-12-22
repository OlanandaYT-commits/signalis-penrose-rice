# Как помочь проекту / Contributing

[Русский](#русский) · [English](#english)

## Русский

Нужен только бесплатный аккаунт GitHub.

- **Идея:** заполните форму [«Предложить идею»](https://github.com/OlanandaYT-commits/signalis-penrose-rice/issues/new?template=1-idea-ru.yml).
- **Ошибка:** заполните форму [«Сообщить об ошибке»](https://github.com/OlanandaYT-commits/signalis-penrose-rice/issues/new?template=2-bug-ru.yml).
- **Уязвимость:** не пишите в открытые формы. Сообщите закрыто, как сказано в [SECURITY.md](SECURITY.md).
- **Код:** сделайте fork, отдельную ветку и pull request в `main`. Одна вещь на один pull request, большую задумку сначала обсудите через форму идеи. Проверки из [check.yml](.github/workflows/check.yml) должны проходить, а запустить shell без экрана можно по [docs/headless-test.md](docs/headless-test.md). Пробуйте на ноутбуке только во вложенной сессии Niri.
- **Плагин:** как сделать и добавить в маркет, описано в [docs/plugins.md](docs/plugins.md).
- **Обои:** свои картинки для себя кладите в `~/.local/share/penrose/wallpapers/`. Чтобы добавить обои в проект, откройте pull request с файлом в `quickshell/penrose/assets/wallpapers/` и напишите в [CREDITS.md](CREDITS.md), кто автор и что он разрешил.

**Чужие картинки, музыку, шрифты и код добавляйте только с разрешения автора** (или если их лицензия это позволяет). Картинки и другие материалы из самой игры SIGNALIS в проект не берём.

Правила интерфейса: ничего не мигает и не вспыхивает, клавиши пользователя остаются главными.

Всё, что вы присылаете в проект, публикуется под [лицензией MIT](LICENSE).

## English

All you need is a free GitHub account.

- **Idea:** fill in [Suggest an idea](https://github.com/OlanandaYT-commits/signalis-penrose-rice/issues/new?template=3-idea-en.yml).
- **Bug:** fill in [Report a bug](https://github.com/OlanandaYT-commits/signalis-penrose-rice/issues/new?template=4-bug-en.yml).
- **Vulnerability:** do not use the public forms. Report it privately, as [SECURITY.md](SECURITY.md) says.
- **Code:** fork, make a branch and open a pull request to `main`. One thing per pull request; discuss a big change in an idea form first. The checks in [check.yml](.github/workflows/check.yml) must pass, and [docs/headless-test.md](docs/headless-test.md) runs the shell without a screen. On a laptop, try it only in a nested Niri session.
- **Plugin:** [docs/plugins.md](docs/plugins.md) says how to make one and list it in the market.
- **Wallpapers:** pictures for yourself go in `~/.local/share/penrose/wallpapers/`. To add one to the project, open a pull request with the file in `quickshell/penrose/assets/wallpapers/` and name the author and their permission in [CREDITS.md](CREDITS.md).

**Add other people's pictures, music, fonts or code only with the author's permission** (or when their licence allows it). We do not take pictures or other material from the SIGNALIS game itself.

Interface rules: nothing blinks or flashes, and the user's own shortcuts stay in charge.

Everything you send to the project is published under the [MIT License](LICENSE).

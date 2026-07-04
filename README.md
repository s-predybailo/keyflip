# KeyFlip

Открытая альтернатива Punto Switcher. Конвертирует текст, набранный в неправильной раскладке — `Ghbdtn` → `Привет`.

## Скачать

**[Releases → скачать KeyFlip.dmg](https://github.com/s-predybailo/keyflip/releases)**

Инструкция по установке: [docs/INSTALL.ru.md](docs/INSTALL.ru.md)

## Возможности (v0.1)

- Выделите текст и нажмите **Option (⌥)** — конвертация между QWERTY и ЙЦУКЕН
- Приложение в строке меню — без иконки в Dock
- Работает через Универсальный доступ с запасным вариантом через буфер обмена

## Быстрый старт

1. Скачайте DMG из [Releases](https://github.com/s-predybailo/keyflip/releases)
2. Перетащите KeyFlip в **Программы**
3. Выдайте **Универсальный доступ** и **Мониторинг ввода**
4. Выделите `Ghbdtn` и нажмите **Option**

## Примеры

```
Ghbdtn        →  Привет
Привет        →  Ghbdtn
Ghbdtn, vbh!  →  Привет, мир!
```

## Структура проекта

```
keyflip/
├── crates/layout-core/   # Rust-библиотека конвертации (QWERTY ↔ ЙЦУКЕН)
├── apps/macos/           # macOS-приложение (Swift)
├── docs/                 # Инструкции для пользователей и релизов
└── .github/workflows/    # CI и публикация релизов
```

## Разработка

### Rust

```bash
cargo test
```

### macOS

```bash
./apps/macos/build_app.sh
./apps/macos/install_app.sh   # установка в /Applications
```

Подробнее: [apps/macos/README.md](apps/macos/README.md)

### Релиз на GitHub

```bash
git tag v0.1.0
git push origin v0.1.0
```

См. [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md)

## Roadmap

| Версия | Функция |
|--------|---------|
| v0.1 | Хоткей + выделенный текст (macOS) |
| v0.2 | Конвертация последнего слова без выделения |
| v0.3 | Автоисправление по пробелу + словарь |
| v0.4 | Linux |
| v0.5 | Windows |

## Лицензия

MIT — см. [LICENSE](LICENSE).

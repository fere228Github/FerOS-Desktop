# FerOS Desktop

**FerOS** — живая операционная система на базе **Debian 13 (trixie)** с собственным
бутом, установщиком на Calamares, упором на анонимность и игры.

Рядом лежит Android-FerOS (`../README.md`, Redmi Note 5A / NetHunter) — это
отдельная ветка, здесь не трогается. Эта папка — десктоп.

## Что внутри

| Слой | Реализация |
|---|---|
| База | Debian 13 trixie, `live-build`, amd64, squashfs |
| Установщик | Calamares (брендированный FerOS), пресеты `full`/`anonymity`/`gaming` (выбор при загрузке: `feros_preset=anonymity` или `/etc/feros/preset`) |
| Анонимность | `tor` + `torsocks`, `i2pd`, `firejail`, `apparmor`, `ufw` (default deny out), `macchanger`, отключённая телеметрия, случайный hostname/MAC на boot |
| Игры | Steam нативный (`steam-installer`, contrib), Lutris, WineHQ `winehq-stable` + winetricks (Windows-приложения из коробки), `mangohud`, `gamemode`, драйверы `firmware-*`, microcode (gamescope подтягивается из trixie-backports через lutris) |
| Android | Waydroid (upstream-репозиторий): Android-приложения на рабочем столе, образ LineageOS качается при первом входе (`waydroid-first-run.sh`) |
| Telegram | `telegram-desktop` + встроенный MTProto-прокси `mtg` (FakeTLS/WS, порт 443, секрет в `/etc/feros/mtg.secret`) |
| Логотип | `branding/logo.svg` — буква F в виде пламени/метки, используется в Calamares, Plymouth и GRUB |
| Рабочий стол | GNOME 47 + libadwaita в Material You-стиле: чёрно-жёлтая тема, акцент `#f5c400`, тёмная схема, Papirus-Dark, adw-gtk3-dark, dash-to-dock (хук `0400-m3-style.chroot`) |

## Логотип и тема

`branding/FerOS-logo.jpg` / `branding/logo.png` — основной логотип FerOS. Цвета темы: `#f5c400` (жёлтый) + `#111111` (чёрный).
Конвертируется в PNG для Calamares скриптом `scripts/make-logo-png.sh` (нужен `inkscape` или `rsvg-convert`).

## Сборка (на Linux / WSL Debian)

```bash
sudo apt update && sudo apt install -y live-build debootstrap squashfs-tools xorriso
./scripts/build-iso.sh            # -> out/feros-desktop-*.iso
./scripts/build-iso.sh --preset anonymity   # только анонимный стек
./scripts/build-iso.sh --preset gaming      # только игровой стек
```

ISO грузится в Live-режиме. Установщик — `FerOS Install System` на рабочем столе
_live-сессии (autostart из `config/includes.chroot/usr/share/applications/`).

Сборка с Windows (WSL уже включён после перезагрузки) — одна команда из папки проекта:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build-windows.ps1 -Preset full
```

## Структура

```
FerOS-Desktop/
├── branding/                  logo.svg, splash, превью анимации
├── config/                    live-build config
│   ├── bootloaders/grub-pc/   тема/конфиг GRUB
│   ├── calamares/             modules/*.conf, settings.conf, branding.desc
│   ├── hooks/                 live/binary хуки
│   ├── includes.chroot/       файлы, попадающие в систему
│   └── packages/              списки пакетов по пресетам
├── installer/
│   └── presets.conf           пресеты выбора (копируется в /etc/calamares/presets.conf)
├── scripts/
│   ├── build-iso.sh           сборка ISO (Linux/WSL)
│   ├── build-windows.ps1      сборка ISO из Windows через WSL
│   ├── verify.sh              проверка ISO в QEMU
│   ├── make-release.py        SHA256, резка ISO, release.json, обновление установщиков
│   ├── split-iso.py           резка ISO на части для GitHub Release
│   ├── upload-archive-org.py  загрузка ISO на archive.org
│   ├── fetch-mtg.py           скачать mtg (MTProto proxy)
│   ├── fetch-waydroid.py      скачать waydroid .deb
│   ├── make-logo-png.sh       конвертация логотипа в PNG
│   └── make-boot-animation.py генерация Plymouth-анимации
├── release.json               манифест актуального релиза (ISO, SHA256, ссылки)
├── install-online.ps1         онлайн-установщик (Windows)
└── install-online.sh          онлайн-установщик (Linux/macOS)
```

### Пресеты установки

Каждый ISO содержит все три стека; при установке можно выбрать, что доустановить в
целевую систему, через параметр ядра `feros_preset=anonymity` (или `gaming`, `full`,
по умолчанию `full`), либо создав `/etc/feros/preset` в live-сессии. Модуль
Calamares `feros-preset` читает `/etc/calamares/presets.conf` и передаёт пакеты
модулю `packages`, а выбранный пресет сохраняется в `/etc/feros/preset`.

## Запуск в QEMU для проверки

```bash
./scripts/verify.sh out/feros-desktop-*.iso   # поднимает qemu с ISO, 4G RAM, 25G диск
```

## Онлайн-установка

Основной источник образа — archive.org (один файл). Fallback — части в GitHub Releases
(ограничение 2 ГБ на ассет). Установщик сам качает образ, сверяет SHA256 и (по желанию)
пишет флешку:

- Windows (от администратора для записи): `powershell -ExecutionPolicy Bypass -File .\install-online.ps1`
- Linux/macOS: `./install-online.sh` или `sudo ./install-online.sh --write /dev/sdX`

Ссылки (актуальная версия 1.1):
- archive.org: https://archive.org/details/feros-desktop-1.1
- GitHub Release: https://github.com/fere228Github/FerOS-Desktop/releases/tag/v1.1.0
- Манифест: `release.json` (имя ISO, SHA256, части, URL)

SHA256 полного образа `feros-desktop-full-2026-12-24.iso`:
`fea217cf39eadb1a91f3eb46a84ee878690e2386f645a359b3d605f924b2edb3`

## Выпуск нового релиза

```bash
./scripts/build-iso.sh --preset full
python scripts/make-release.py out/feros-desktop-full-YYYY-MM-DD.iso --version X.Y --tag vX.Y.0 --archive-id feros-desktop-X.Y
python scripts/upload-archive-org.py
gh release upload vX.Y.0 out/*.iso.001 out/*.iso.002 out/SHA256SUMS.txt
```

`make-release.py` считает SHA256, режет ISO на части <2 ГБ, пишет `release.json`
и обновляет URL/хеши в `install-online.sh`, `install-online.ps1`, `upload-archive-org.py`.

После каждого релиза FerOS Desktop обязательно обновить ссылки/версию на сайте: `D:\FerOS\website\index.html` (кнопка скачивания, promo, ссылки на GitHub Release/archive.org, текст версии).

## Лицензии

Debian и пакеты — по своим лицензиям (GPL/Apache/BSD). Брендинг FerOS — MIT.
Tor/I2P/Steam/Wine — их собственные условия, система их не перелицензирует.

# FerOS Desktop

**FerOS** — живая операционная система на базе **Debian 13 (trixie)** с собственным
бутом, установщиком на Calamares, упором на анонимность и игры.

Рядом лежит Android-FerOS (`../README.md`, Redmi Note 5A / NetHunter) — это
отдельная ветка, здесь не трогается. Эта папка — десктоп.

## Что внутри

| Слой | Реализация |
|---|---|
| База | Debian 13 trixie, `live-build`, amd64, squashfs |
| Установщик | Calamares (брендированный FerOS), пресеты: `anonymity`, `gaming`, `full` |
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
│   └── presets.conf           пресеты выбора в Calamares welcome
├── scripts/
│   ├── build-iso.sh           сборка ISO (Linux/WSL)
│   ├── build-windows.ps1      сборка ISO из Windows через WSL
│   ├── verify.sh              проверка ISO в QEMU
│   ├── split-iso.py           резка ISO на части для GitHub Release
│   ├── upload-archive-org.py  загрузка ISO на archive.org
│   ├── fetch-mtg.py           скачать mtg (MTProto proxy)
│   ├── fetch-waydroid.py      скачать waydroid .deb
│   └── make-boot-animation.py генерация Plymouth-анимации
├── install-online.ps1         онлайн-установщик (Windows)
└── install-online.sh          онлайн-установщик (Linux/macOS)
```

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

Ссылки:
- archive.org: https://archive.org/details/feros-desktop-1.0
- GitHub Release: https://github.com/fere228Github/FerOS-Desktop/releases/tag/v1.0

SHA256 полного образа v1.0: `db442b1f334017a7b6cdbf3200516231d8700def77fdc5525924aa56bdf41aa3`

## Лицензии

Debian и пакеты — по своим лицензиям (GPL/Apache/BSD). Брендинг FerOS — MIT.
Tor/I2P/Steam/Wine — их собственные условия, система их не перелицензирует.

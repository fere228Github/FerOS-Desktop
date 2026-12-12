#!/bin/sh
# FerOS: Android с коробки. При первом входе качаем LineageOS-образ Waydroid (~1.5 ГБ)
# и поднимаем binderfs. Дальше Android-приложения живут на рабочем столе GNOME.
MARK=/var/lib/feros/waydroid-initialized
[ -e "$MARK" ] && exit 0
command -v waydroid >/dev/null || exit 0
: > /tmp/feros-waydroid.log 2>/dev/null || true
pkexec sh -c '
  modprobe binder_linux 2>/dev/null || true
  lsmod | grep -q binder_linux || echo "binder_linux не встал — проверь ядро (на Debian trixie модуль в linux-modules)" >> /tmp/feros-waydroid.log
  waydroid init >> /tmp/feros-waydroid.log 2>&1
  mkdir -p /var/lib/feros && touch /var/lib/feros/waydroid-initialized
' >/dev/null 2>&1 || true
notify-send "FerOS" "Android-образ Waydroid готов — запускай приложения с рабочего стола" 2>/dev/null || true

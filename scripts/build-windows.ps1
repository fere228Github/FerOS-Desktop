# FerOS Desktop: сборка ISO из Windows после перезагрузки (WSL-компонент уже включён).
# Запуск: powershell -ExecutionPolicy Bypass -File scripts\build-windows.ps1 [-Preset full]
param([ValidateSet("full","anonymity","gaming")][string]$Preset = "full")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot   # FerOS-Desktop\

# Путь проекта в WSL-нотации: C:\... -> /mnt/c/...
$drive = $root.Substring(0,1).ToLower()
$wslRoot = "/mnt/$drive" + ($root.Substring(2) -replace '\\','/')
# Одна строка через ';': wsl.exe в PS 5.1 склеивает аргументы пробелами, переводы строк теряются.
# Сборка — в нативной ФС WSL (/root/feros-build): на /mnt/c (NTFS) debootstrap падает на tar.
$init = "set -e; export DEBIAN_FRONTEND=noninteractive; apt-get update -qq; apt-get install -y -qq live-build xorriso syslinux isolinux squashfs-tools debootstrap dosfstools mtools rsync; rm -rf /root/feros-build/chroot /root/feros-build/binary /root/feros-build/.build; mkdir -p /root/feros-build; rsync -a --delete --exclude /chroot/ --exclude /binary/ --exclude /.build/ --exclude /out/ --exclude /build.log $wslRoot/ /root/feros-build/; cd /root/feros-build; find . -name '*.sh' -exec chmod +x {} +; find config/hooks -type f -exec chmod +x {} +; ./scripts/build-iso.sh --preset $Preset; mkdir -p $wslRoot/out; cp -v out/*.iso $wslRoot/out/; rm -rf $wslRoot/chroot $wslRoot/binary $wslRoot/.build"
wsl -d Debian -u root -- bash -lc $init
if ($LASTEXITCODE -ne 0) { throw "сборка упала, код $LASTEXITCODE" }
Write-Host "ISO лежит тут: $root\out\"
Get-ChildItem "$root\out\*.iso" | Select-Object FullName, @{n='MB';e={[math]::Round($_.Length/1MB,1)}}

# FerOS Online Installer (Windows)
# Качает образ FerOS Desktop с GitHub Release (2 части <2ГБ), склеивает, сверяет SHA256
# и по выбору пишет на выбранный физический диск (флешку). Запуск от администратора НЕ обязателен
# для скачивания; запись на диск требует админа и подтверждения.
param(
  [string]$OutDir = "$env:USERPROFILE\Downloads\FerOS",
  [string]$ExpectedHash = "db442b1f334017a7b6cdbf3200516231d8700def77fdc5525924aa56bdf41aa3",
  [switch]$SkipWrite
)
$ErrorActionPreference = "Stop"
$Base = "https://github.com/fere228Github/FerOS-Desktop/releases/download/v1.0"
$Parts = @("feros-desktop-full-2026-12-11.iso.001", "feros-desktop-full-2026-12-11.iso.002")
New-Item -ItemType Directory -Force $OutDir | Out-Null

foreach ($p in $Parts) {
  $dest = Join-Path $OutDir $p
  Write-Host "Скачиваю $p ..."
  curl.exe -L -C - --retry 5 --retry-delay 3 -o $dest "$Base/$p"
  if ($LASTEXITCODE -ne 0) { throw "скачивание $p упало ($LASTEXITCODE)" }
}
curl.exe -L -C - --retry 5 -o (Join-Path $OutDir "SHA256SUMS.txt") "$Base/SHA256SUMS.txt"

$iso = Join-Path $OutDir "feros-desktop-full-2026-12-11.iso"
Write-Host "Склеиваю образ ..."
$out = [IO.File]::Create($iso)
try {
  foreach ($p in $Parts) {
    $in = [IO.File]::OpenRead((Join-Path $OutDir $p))
    $in.CopyTo($out); $in.Close()
  }
} finally { $out.Close() }

Write-Host "Проверяю SHA256 ..."
$hash = (Get-FileHash $iso -Algorithm SHA256).Hash.ToLower()
if ($hash -ne $ExpectedHash.ToLower()) { throw "хеш не сошёлся: $hash" }
Write-Host "OK: $iso (SHA256 совпал)"

if ($SkipWrite) { Write-Host "Готово. -SkipWrite: диск не трогал."; return }

# --- запись на флешку/диск ---
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { throw "Для записи на диск нужен запуск от администратора. ISO уже скачан: $iso" }
$disks = Get-Disk | Where-Object { -not $_.IsBoot -and -not $_.IsSystem }
if (-not $disks) { throw "Подходящих съёмных дисков не найдено" }
$disks | Select-Object Number, FriendlyName, @{n='GB';e={[math]::Round($_.Size/1GB,1)}}, BusType | Format-Table -AutoSize
$num = Read-Host "Номер диска для записи (флешки)"
$disk = $disks | Where-Object Number -eq $num
if (-not $disk) { throw "нет такого диска" }
$confirm = Read-Host "Диск $($disk.FriendlyName) будет полностью стёрт. Введи ERASE $num для подтверждения"
if ($confirm -ne "ERASE $num") { throw "отменено" }

$target = "\\.\PhysicalDrive$num"
$fs = [IO.FileStream]::new($target, [IO.FileMode]::Open, [IO.FileAccess]::Write, [IO.FileShare]::ReadWrite)
try {
  $src = [IO.File]::OpenRead($iso)
  $buf = New-Object byte[] (8MB)
  $total = 0
  while (($n = $src.Read($buf, 0, $buf.Length)) -gt 0) { $fs.Write($buf, 0, $n); $total += $n }
  $fs.Flush(); $src.Close()
  Write-Host "Записано байт: $total -> $target"
} finally { $fs.Close() }
Write-Host "Готово. Загружайся с этой флешки (UEFI) и ставь FerOS."

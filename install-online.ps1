# FerOS Online Installer (Windows)
# Основной источник: archive.org (один файл). Fallback: GitHub Release (2 части <2ГБ).
# Скачивает образ, сверяет SHA256 и по выбору пишет на выбранный физический диск (флешку).
# Запись на диск требует администратора и подтверждения.
param(
  [string]$OutDir = "$env:USERPROFILE\Downloads\FerOS",
  [string]$ExpectedHash = "fea217cf39eadb1a91f3eb46a84ee878690e2386f645a359b3d605f924b2edb3"
  [switch]$SkipWrite
)
$ErrorActionPreference = "Stop"
$IsoName = "feros-desktop-full-2026-12-24.iso"
$ArchiveUrl = "https://archive.org/download/feros-desktop-1.1/feros-desktop-full-2026-12-24.iso"
$ReleaseBase = "https://github.com/fere228Github/FerOS-Desktop/releases/download/v1.1.0"
$Parts = @("feros-desktop-full-2026-12-24.iso.001", "feros-desktop-full-2026-12-24.iso.002")
New-Item -ItemType Directory -Force $OutDir | Out-Null
$iso = Join-Path $OutDir $IsoName

function Test-Hash($path) {
  if (-not (Test-Path $path)) { return $false }
  ((Get-FileHash $path -Algorithm SHA256).Hash.ToLower() -eq $ExpectedHash.ToLower())
}

Write-Host "Пробую archive.org (один файл) ..."
curl.exe -L -C - --retry 5 --retry-delay 3 -o $iso $ArchiveUrl
if ($LASTEXITCODE -ne 0 -or -not (Test-Hash $iso)) {
  Write-Host "archive.org не дал целый файл - беру части с GitHub Release ..."
  Remove-Item $iso -Force -ErrorAction SilentlyContinue
  foreach ($p in $Parts) {
    $dest = Join-Path $OutDir $p
    curl.exe -L -C - --retry 5 --retry-delay 3 -o $dest "$ReleaseBase/$p"
    if ($LASTEXITCODE -ne 0) { throw "скачивание $p упало ($LASTEXITCODE)" }
  }
  $out = [IO.File]::Create($iso)
  try {
    foreach ($p in $Parts) {
      $in = [IO.File]::OpenRead((Join-Path $OutDir $p))
      $in.CopyTo($out); $in.Close()
    }
  } finally { $out.Close() }
}
if (-not (Test-Hash $iso)) { throw "SHA256 не сошёлся после скачивания: $iso" }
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

# Full Set kurulumu: başlatıcıyı kopyalar, masaüstüne kısayol koyar ve oyunu ilk kez indirip açar.
# Sonraki her şeyi (oyun, başlatıcı, simge) kısayol her açılışta kendisi günceller.
$ErrorActionPreference = 'Stop'
$Root = Join-Path $env:LOCALAPPDATA 'FullSet'
New-Item -ItemType Directory -Force -Path $Root | Out-Null
$launcher = Join-Path $Root 'baslat.ps1'
Copy-Item -Path (Join-Path $PSScriptRoot 'baslat.ps1') -Destination $launcher -Force
$icon = Join-Path $Root 'fullset.ico'
Copy-Item -Path (Join-Path $PSScriptRoot 'fullset.ico') -Destination $icon -Force

$desktop = [Environment]::GetFolderPath('Desktop')
$ps = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$sh = New-Object -ComObject WScript.Shell
$path = Join-Path $desktop 'Full Set.lnk'
if (Test-Path $path) { Remove-Item $path -Force }
$lnk = $sh.CreateShortcut($path)
$lnk.TargetPath = $ps
$lnk.Arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $launcher + '"'
$lnk.WorkingDirectory = $Root
$lnk.IconLocation = $icon + ',0'
$lnk.Description = "Full Set: Collector's Shop (her açılışta en güncel sürüm)"
$lnk.Save()
Start-Process -FilePath 'ie4uinit.exe' -ArgumentList '-show' -WindowStyle Hidden -ErrorAction SilentlyContinue

& $ps -NoProfile -ExecutionPolicy Bypass -File $launcher

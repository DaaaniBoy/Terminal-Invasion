# Gera o instalador: exporta o jogo (se o .exe não existir) e compila installer\terminal_invasion.iss.
# Uso: powershell -ExecutionPolicy Bypass -File tools\build_installer.ps1
$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot
$iscc = Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 6\ISCC.exe"
if (-not (Test-Path $iscc)) { $iscc = Join-Path ${env:ProgramFiles(x86)} "Inno Setup 6\ISCC.exe" }
if (-not (Test-Path $iscc)) { throw "Inno Setup 6 nao encontrado (winget install JRSoftware.InnoSetup)" }
$desk = [Environment]::GetFolderPath("Desktop")
$game = Join-Path $desk "Terminal Invasion\Terminal Invasion.exe"
if (-not (Test-Path $game)) { & (Join-Path $PSScriptRoot "export_windows.ps1") }
& $iscc "/DGameExe=$game" "/DOutDir=$desk" (Join-Path $project "installer\terminal_invasion.iss")
if ($LASTEXITCODE -ne 0) { throw "ISCC falhou ($LASTEXITCODE)" }

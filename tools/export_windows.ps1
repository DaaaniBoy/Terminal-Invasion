# Instala os templates de exportação do Godot 4.8 (só Windows) e exporta o jogo.
# Uso: powershell -ExecutionPolicy Bypass -File tools\export_windows.ps1
$ErrorActionPreference = "Stop"
$ver = "4.8.stable"
$url = "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz"
$godot = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$project = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path ([Environment]::GetFolderPath("Desktop")) "Terminal Invasion"
$outExe = Join-Path $outDir "Terminal Invasion.exe"
$tplDir = Join-Path $env:APPDATA "Godot\export_templates\$ver"

if (-not (Test-Path $godot)) { throw "Godot nao encontrado em $godot" }

if (-not (Test-Path (Join-Path $tplDir "windows_release_x86_64.exe"))) {
    $tmp = Join-Path $env:TEMP "godot_templates_$ver"
    New-Item -ItemType Directory -Force $tmp | Out-Null
    $tpz = Join-Path $tmp "templates.tpz"
    if (-not (Test-Path $tpz) -or (Get-Item $tpz).Length -ne 1351038273) {
        Write-Host "Baixando templates (1,35 GB)..."
        curl.exe -L --fail -o $tpz $url
    }
    Write-Host "Extraindo templates do Windows para $tplDir"
    New-Item -ItemType Directory -Force $tplDir | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($tpz)
    try {
        foreach ($e in $zip.Entries) {
            $n = $e.Name
            if ($n -eq "version.txt" -or $n -like "windows_*x86_64*") {
                [System.IO.Compression.ZipFileExtensions]::ExtractToFile($e, (Join-Path $tplDir $n), $true)
                Write-Host "  $n"
            }
        }
    } finally { $zip.Dispose() }
    Remove-Item $tpz
}

New-Item -ItemType Directory -Force $outDir | Out-Null
Write-Host "Exportando para $outExe"
& $godot --headless --path $project --export-release "Windows Desktop" $outExe
if (Test-Path $outExe) {
    $mb = [math]::Round((Get-Item $outExe).Length / 1MB, 1)
    Write-Host "EXPORT_OK $mb MB -> $outExe"
} else {
    Write-Host "EXPORT_FAIL"
}

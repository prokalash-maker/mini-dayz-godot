# ==============================================================================
# Mini DayZ: Build Script for Nintendo Switch 1
# ==============================================================================
# This script exports the game's data pack (minidayz.pck and game.pck) and 
# packages the entire runtime directory for running on a chipped Nintendo Switch
# (Atmosphere / Horizon OS).
# ==============================================================================

$ErrorActionPreference = "Stop"

$ProjectDir = $PSScriptRoot
$BuildDir = Join-Path $ProjectDir "builds\switch"
$OutputDir = Join-Path $BuildDir "minidayz"

# Locate Godot Console Binary
$GodotPaths = @(
    (Join-Path $ProjectDir "..\day-x-apocalypse-source\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64_console.exe"),
    "Godot_v4.7.2-stable_mono_win64_console.exe",
    "godot.exe"
)

$GodotExe = $null
foreach ($path in $GodotPaths) {
    if (Test-Path $path) {
        $GodotExe = $path
        break
    }
}

if (-not $GodotExe) {
    Write-Error "Godot binary not found! Please check your Godot installation."
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Mini DayZ: Building for Nintendo Switch 1" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Godot Engine: $GodotExe" -ForegroundColor Gray
Write-Host "Output Directory: $OutputDir" -ForegroundColor Gray

# Ensure output directory and save directory exist
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
}
$SaveDir = Join-Path $OutputDir "save"
if (-not (Test-Path $SaveDir)) {
    New-Item -ItemType Directory -Force -Path $SaveDir | Out-Null
}

$PckPath = Join-Path $OutputDir "minidayz.pck"
$GamePckPath = Join-Path $OutputDir "game.pck"

# Export the game package (.pck) using the Switch preset
Write-Host "`n[1/4] Exporting project resource package (minidayz.pck & game.pck)..." -ForegroundColor Yellow
& $GodotExe --headless --path "$ProjectDir" --export-pack "Switch" "$PckPath"

if (-not (Test-Path $PckPath)) {
    Write-Error "Failed to generate $PckPath!"
}
Copy-Item -Path $PckPath -Destination $GamePckPath -Force

$FileSizeMB = [math]::Round((Get-Item $PckPath).Length / 1MB, 2)
Write-Host "  -> Successfully built minidayz.pck & game.pck ($FileSizeMB MB)" -ForegroundColor Green

# Export assets package for standalone loader compatibility
Write-Host "`n[2/4] Updating assets directory for Switch loader..." -ForegroundColor Yellow
$ZipPath = Join-Path $OutputDir "minidayz.zip"
$AssetsDir = Join-Path $OutputDir "assets"
if (-not (Test-Path $AssetsDir)) {
    New-Item -ItemType Directory -Force -Path $AssetsDir | Out-Null
}
& $GodotExe --headless --path "$ProjectDir" --export-pack "Switch" "$ZipPath"
if (Test-Path $ZipPath) {
    tar.exe -xf "$ZipPath" -C "$AssetsDir"
    Remove-Item -Path "$ZipPath" -Force
    # Copy project.godot as fallback text configuration for 4.4 loader compatibility
    Copy-Item -Path (Join-Path $ProjectDir "project.godot") -Destination (Join-Path $AssetsDir "project.godot") -Force
    Write-Host "  -> Successfully extracted assets, plain text GD scripts, and project.godot" -ForegroundColor Green
}

# Copy NRO and native ARM64 runtime libraries
Write-Host "`n[3/4] Checking and syncing Switch ARM64 binaries..." -ForegroundColor Yellow
$NroSource = Join-Path $ProjectDir "smwr.nro"
if (Test-Path $NroSource) {
    Copy-Item -Path $NroSource -Destination (Join-Path $OutputDir "minidayz.nro") -Force
    Copy-Item -Path $NroSource -Destination (Join-Path $OutputDir "smwr.nro") -Force
    Write-Host "  -> Copied minidayz.nro & smwr.nro" -ForegroundColor Green
}

$LibDir = Join-Path $ProjectDir "lib\arm64-v8a"
if (Test-Path $LibDir) {
    Copy-Item -Path (Join-Path $LibDir "libgodot_android.so") -Destination (Join-Path $OutputDir "libgodot_android.so") -Force
    Copy-Item -Path (Join-Path $LibDir "libc++_shared.so") -Destination (Join-Path $OutputDir "libc++_shared.so") -Force
    Write-Host "  -> Copied libgodot_android.so and libc++_shared.so" -ForegroundColor Green
}

# Copy Icon
Write-Host "`n[4/4] Preparing Homebrew icon and metadata..." -ForegroundColor Yellow
$LogoSource = Join-Path $ProjectDir "asset\images\gui\menu\minidayz_logo.png"
$IconTarget = Join-Path $OutputDir "icon.png"
if (Test-Path $LogoSource) {
    Copy-Item -Path $LogoSource -Destination $IconTarget -Force
    Write-Host "  -> Icon copied to icon.png" -ForegroundColor Green
}

Write-Host "`n==========================================" -ForegroundColor Cyan
Write-Host "Build complete! Ready for Nintendo Switch!" -ForegroundColor Green
Write-Host "Copy the following folder to your SD card:" -ForegroundColor White
Write-Host "  $OutputDir -> sdmc:/switch/minidayz/" -ForegroundColor Yellow
Write-Host "==========================================" -ForegroundColor Cyan

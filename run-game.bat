@echo off
setlocal
echo Starting Mini DayZ: Survival...
for %%I in ("%~dp0..\day-x-apocalypse-source\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64\Godot_v4.7.2-stable_mono_win64.exe") do set "GODOT_EXE=%%~fI"
for %%I in ("%~dp0.") do set "PROJECT_DIR=%%~fI"

if not exist "%GODOT_EXE%" (
    echo Godot executable not found: "%GODOT_EXE%"
    pause
    exit /b 1
)

start "" "%GODOT_EXE%" --path "%PROJECT_DIR%"

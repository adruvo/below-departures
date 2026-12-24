@echo off
rem Exports release builds into build\. Needs the Godot 4.7.2 export templates.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
rem Steam builds need the GodotSteam binaries. Without them the export still works, on NullBackend.
call "%~dp0fetch_godotsteam.cmd" || echo WARNING: exporting without GodotSteam.
if not exist addons\simulation\bin\windows\below_departures.dll (
    echo The simulation is missing. Run tools\build_native.cmd first.
    exit /b 1
)
python tools\build_id.py || exit /b 1
"%GODOT_BIN%" --headless --path . --import >nul 2>&1

if not exist build\windows mkdir build\windows
if not exist build\linux mkdir build\linux
if not exist build\demo_windows mkdir build\demo_windows
if not exist build\demo_linux mkdir build\demo_linux
"%GODOT_BIN%" --headless --path . --export-release "Windows Desktop" build/windows/BelowDepartures.exe || exit /b 1
"%GODOT_BIN%" --headless --path . --export-release "Linux" build/linux/BelowDepartures.x86_64 || exit /b 1
"%GODOT_BIN%" --headless --path . --export-release "Windows Demo" build/demo_windows/BelowDeparturesDemo.exe || exit /b 1
"%GODOT_BIN%" --headless --path . --export-release "Linux Demo" build/demo_linux/BelowDeparturesDemo.x86_64 || exit /b 1
if not exist build\windows\BelowDepartures.exe exit /b 1
if not exist build\linux\BelowDepartures.x86_64 exit /b 1
if not exist build\demo_windows\BelowDeparturesDemo.exe exit /b 1
if not exist build\demo_linux\BelowDeparturesDemo.x86_64 exit /b 1
echo Export OK: build\windows, build\linux and the two demos
exit /b 0

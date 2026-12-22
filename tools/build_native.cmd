@echo off
rem Builds the simulation (native\) and puts the library where Godot loads it.
rem Needs Rust (https://rustup.rs). CARGO_TARGET_DIR is respected.
setlocal
cd /d "%~dp0..\native"
if "%CARGO_TARGET_DIR%"=="" set "CARGO_TARGET_DIR=%cd%\target"
cargo build --release --package bridge || exit /b 1
if not exist "..\addons\simulation\bin\windows" mkdir "..\addons\simulation\bin\windows"
copy /y "%CARGO_TARGET_DIR:/=\%\release\below_departures.dll" "..\addons\simulation\bin\windows\" >nul || exit /b 1
echo Built addons\simulation\bin\windows\below_departures.dll

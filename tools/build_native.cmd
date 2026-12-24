@echo off
rem Builds the simulation (native\) and puts the library where Godot loads it, twice: with the solver bot for
rem the editor, tools and tests, and without it for exports.
rem   tools\build_native.cmd          both
rem   tools\build_native.cmd tools    only the one for tools and tests
rem Needs Rust (https://rustup.rs). CARGO_TARGET_DIR is respected.
setlocal
cd /d "%~dp0..\native"
if "%CARGO_TARGET_DIR%"=="" set "CARGO_TARGET_DIR=%cd%\target"
set "BUILT=%CARGO_TARGET_DIR:/=\%\release\below_departures.dll"
set "HOME_DIR=..\addons\simulation\bin\windows"
if not exist "%HOME_DIR%" mkdir "%HOME_DIR%"
cargo build --release --locked --package bridge --features tools || exit /b 1
copy /y "%BUILT%" "%HOME_DIR%\below_departures_tools.dll" >nul || exit /b 1
if /i "%~1"=="tools" goto done
cargo build --release --locked --package bridge || exit /b 1
copy /y "%BUILT%" "%HOME_DIR%\below_departures.dll" >nul || exit /b 1
:done
echo Built addons\simulation\bin\windows

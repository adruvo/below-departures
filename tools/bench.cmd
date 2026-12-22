@echo off
rem Frame times of the view with the stress machine. The rules alone: cargo bench in native\
rem   tools\bench.cmd [blocks]      155 blocks are 60 000 bags. Renders 2560x1440 pixels.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "BLOCKS=%~1"
if "%BLOCKS%"=="" set "BLOCKS=155"
"%GODOT_BIN%" --path . --resolution 1600x900 -- --bench=%BLOCKS%
exit /b %ERRORLEVEL%

@echo off
rem Frame times of the view with the stress machine. The rules alone: cargo bench in native\
rem   tools\bench.cmd [blocks] [WxH]      155 blocks are 60 000 bags, at 2560x1440
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "BLOCKS=%~1"
if "%BLOCKS%"=="" set "BLOCKS=155"
set "SIZE=%~2"
if "%SIZE%"=="" set "SIZE=2560x1440"
"%GODOT_BIN%" --path . --resolution %SIZE% -- --bench=%BLOCKS%
exit /b %ERRORLEVEL%

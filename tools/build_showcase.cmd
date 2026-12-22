@echo off
rem Makes content\showcase.json, the running airport behind the main menu.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . -s res://tools/build_showcase.gd
exit /b %ERRORLEVEL%

@echo off
rem Draws the flight symbols (art\symbols) into assets\textures\symbols.png.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . -s res://tools/build_symbols.gd
exit /b %ERRORLEVEL%

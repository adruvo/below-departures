@echo off
rem Photographs the parts for the build bar into assets\textures\parts. Opens a small window.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --path . --resolution 640x360 -- --thumbnails
exit /b %ERRORLEVEL%

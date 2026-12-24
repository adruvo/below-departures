@echo off
rem Photographs the finds of the shelf into assets\textures\finds and the people who sign into
rem assets\textures\people. Opens a small window.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --path . --resolution 640x360 -- --keepsakes
exit /b %ERRORLEVEL%

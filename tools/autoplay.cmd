@echo off
rem Scripted visual playtest with screenshots in out\autoplay\. Opens a real window.
rem   tools\autoplay.cmd               1920x1080
rem   tools\autoplay.cmd 1280x800      Steam Deck size (any WxH works)
rem   tools\autoplay.cmd 1920x1080 career   every airport up to its goal
rem   tools\autoplay.cmd 1920x1080 career old_harbour   only that one
rem   tools\autoplay.cmd 1920x1080 career old_harbour out\autoplay\old_harbour_night05.json   from that night on
rem   tools\autoplay.cmd 1920x1080 demo     the demo from its menu to its last page
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "SIZE=%~1"
if "%SIZE%"=="" set "SIZE=1920x1080"
set "SCENE=%~2"
if "%SCENE%"=="" set "SCENE=smoke"
set "ONLY="
if not "%~3"=="" set "ONLY=airport=%~3"
if not "%~4"=="" set "ONLY=%ONLY% save=%~4"
"%GODOT_BIN%" --path . --resolution %SIZE% -- --autoplay=%SCENE% %ONLY%
exit /b %ERRORLEVEL%

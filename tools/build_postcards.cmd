@echo off
rem Photographs every airport for the page where the player chooses one. Opens a small window.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "PHOTO="%GODOT_BIN%" --path . --resolution 1120x400 -- --shot=res://assets/textures/airports"
%PHOTO%/puddleton.png airport=puddleton day=10 seconds=150 cell=24,2 distance=33 yaw=24 signs=off || exit /b 1
%PHOTO%/alpine_halt.png airport=alpine_halt day=10 seconds=352 cell=24,7 distance=34 yaw=24 signs=off || exit /b 1
%PHOTO%/costa_mirage.png airport=costa_mirage day=12 seconds=318 cell=47,8 distance=34 yaw=24 signs=off || exit /b 1
%PHOTO%/old_harbour.png airport=old_harbour day=14 seconds=378 cell=26,7 distance=34 yaw=24 signs=off || exit /b 1

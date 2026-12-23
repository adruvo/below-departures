@echo off
rem Photographs every airport for the page where the player chooses one. Nobody has built anything
rem there: how the machine could look is for the player to find out. Opens a small window.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "PHOTO="%GODOT_BIN%" --path . --resolution 1120x400 -- --shot=res://assets/textures/airports"
%PHOTO%/puddleton.png airport=puddleton day=1 bot=off seconds=48 cell=24,2 distance=33 yaw=24 signs=off || exit /b 1
%PHOTO%/alpine_halt.png airport=alpine_halt day=1 bot=off seconds=60 cell=24,7 distance=34 yaw=24 signs=off || exit /b 1
%PHOTO%/costa_mirage.png airport=costa_mirage day=1 bot=off seconds=60 cell=18,9 distance=36 yaw=24 signs=off || exit /b 1
%PHOTO%/old_harbour.png airport=old_harbour day=1 bot=off seconds=60 cell=26,7 distance=34 yaw=24 signs=off || exit /b 1
%PHOTO%/fogmoor.png airport=fogmoor day=1 bot=off seconds=110 cell=18,10 distance=40 yaw=24 signs=off || exit /b 1
%PHOTO%/dune_gate.png airport=dune_gate day=1 bot=off seconds=134 cell=44,6 distance=36 yaw=24 signs=off || exit /b 1
%PHOTO%/aurora_north.png airport=aurora_north day=1 bot=off seconds=60 cell=36,6 distance=36 yaw=24 signs=off || exit /b 1
%PHOTO%/meridian.png airport=meridian day=1 bot=off seconds=168 cell=17,8 distance=40 yaw=24 signs=off || exit /b 1

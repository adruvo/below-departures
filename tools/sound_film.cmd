@echo off
rem Plays recorded days of the real game into sound files, without a loudspeaker:
rem   tools\sound_film.cmd [puddleton costa] [workshop or planned]
rem The films go to FILM_OUT, by default out\sound; art\audio\scenes.py cuts and measures the scenes.
rem FILM_SAVES is the folder with the kept nights, see tools\film.cmd.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
if "%FILM_SAVES%"=="" echo Set FILM_SAVES to the folder with the kept nights.& exit /b 1
if "%FILM_OUT%"=="" set "FILM_OUT=%CD%\out\sound"
if not exist "%FILM_OUT%" mkdir "%FILM_OUT%"
set "NAMES="
set "DESIGN="
set "ENDING="
for %%W in (%*) do (
    if /i "%%W"=="workshop" (set "DESIGN=workshop"& set "ENDING=_workshop") else if /i "%%W"=="planned" (set "DESIGN=planned"& set "ENDING=_planned") else call set "NAMES=%%NAMES%% %%W"
)
if "%NAMES%"=="" set "NAMES=puddleton costa"
rem The movie writer takes its size from the project. This file is only there while it runs.
> override.cfg echo [display]
>> override.cfg echo window/size/window_width_override=320
>> override.cfg echo window/size/window_height_override=180
>> override.cfg echo [editor]
>> override.cfg echo movie_writer/video_quality=0.1
for %%N in (%NAMES%) do (
    echo playing %%N
    "%GODOT_BIN%" --path . --audio-driver Dummy --fixed-fps 60 --disable-vsync --write-movie "%FILM_OUT%\%%N%ENDING%.avi" -- --sound-film=%%N "saves=%FILM_SAVES%" %DESIGN% || set "FAILED=1"
)
del override.cfg
if defined FAILED exit /b 1
exit /b 0

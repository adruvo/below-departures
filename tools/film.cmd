@echo off
rem Films takes of the real game for the store: tools\film.cmd [chute rush build ...], no name = all.
rem The films (motion JPEG, 60 frames a second, 1920x1080) go to FILM_OUT, by default out\film.
rem Stills and the list of cuts always go to out\film. See tools\film.gd.
rem FILM_SAVES is the folder with the nights to film: cargo run --release --example career with
rem KEEP=<folder>, see docs\testing.md.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
if "%FILM_SAVES%"=="" echo Set FILM_SAVES to the folder with the kept nights.& exit /b 1
if "%FILM_OUT%"=="" set "FILM_OUT=%CD%\out\film"
if not exist "%FILM_OUT%" mkdir "%FILM_OUT%"
set "NAMES=%*"
if "%NAMES%"=="" set "NAMES=chute rush build snow summer floors fog carts power cause goal demo"
rem A window with a frame cannot be as large as the screen, and the picture would be smaller. This
rem file is only there while the films are made.
> override.cfg echo [display]
>> override.cfg echo window/size/borderless=true
>> override.cfg echo window/size/window_width_override=1920
>> override.cfg echo window/size/window_height_override=1080
>> override.cfg echo [editor]
>> override.cfg echo movie_writer/video_quality=0.96
for %%N in (%NAMES%) do (
    echo filming %%N
    "%GODOT_BIN%" --path . --resolution 1920x1080 --fixed-fps 60 --write-movie "%FILM_OUT%\%%N.avi" -- --film=%%N "saves=%FILM_SAVES%" || set "FAILED=1"
)
del override.cfg
if defined FAILED exit /b 1
exit /b 0

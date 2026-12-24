@echo off
rem The single long frames of a large airport: saving, the start and the end of a day.
rem   tools\moments.cmd out\nights\meridian_24.json meridian
rem The night comes from: set KEEP=<folder> and cargo run --release -p prover --example career -- meridian 1 24
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --path . --resolution 1600x900 -- --moments=%1 airport=%2
exit /b %ERRORLEVEL%

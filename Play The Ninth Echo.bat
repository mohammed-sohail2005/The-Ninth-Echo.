@echo off
rem Starts the game. Godot 4.8 must be in tools\godot (see README.md).
cd /d "%~dp0"
set "GODOT=tools\godot\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot was not found at %GODOT%
  echo Download "Godot Engine 4.8 - Windows" from https://godotengine.org/download/archive/4.8-stable/
  echo and unzip it into the tools\godot folder, then run this again.
  pause
  exit /b 1
)
if not exist ".godot\global_script_class_cache.cfg" (
  echo Preparing the game for its first run...
  "%GODOT%" --headless --path . --import
)
start "" "%GODOT%" --path .

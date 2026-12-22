@echo off
rem Abre el juego. Con "Jugar.bat editor" abre el proyecto en el editor de Godot.
setlocal
set "EXE="
for /f "delims=" %%G in ('where godot 2^>nul') do if not defined EXE set "EXE=%%G"
if not defined EXE for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do for %%G in ("%%D\Godot_v*_win64.exe") do set "EXE=%%G"
if not defined EXE (
  echo No encuentro Godot 4. Instalalo con:  winget install GodotEngine.GodotEngine
  pause
  exit /b 1
)
if /i "%~1"=="editor" (start "" "%EXE%" --editor --path "%~dp0.") else (start "" "%EXE%" --path "%~dp0.")

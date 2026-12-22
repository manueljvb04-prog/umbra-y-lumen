@echo off
rem Crea dist\Umbra y Lumen.zip para enviarselo a tu rival.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\empaquetar.ps1"
pause

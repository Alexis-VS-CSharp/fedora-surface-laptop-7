@echo off
rem Double-click to copy the Surface Laptop 7 firmware to a USB stick (see copy-sl7-firmware.ps1).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0copy-sl7-firmware.ps1" %*

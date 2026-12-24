@echo off
title PC-Free - NEW Windows Remote Desktop
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0PC-Free-Connect-New.ps1"
if errorlevel 1 pause

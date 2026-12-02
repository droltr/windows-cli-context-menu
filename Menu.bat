@echo off
REM SPDX-License-Identifier: GPL-3.0-or-later
setlocal
title AI Cli Tools
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0menu.ps1"
exit /b %errorlevel%

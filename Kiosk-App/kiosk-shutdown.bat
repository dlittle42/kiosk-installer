@echo off
title Chrome Kiosk Shutdown
color 0C

set SERVER_PROCESS=node.exe
set CHROME_PROCESS=chrome.exe

echo Stopping Chrome...
taskkill /F /IM %CHROME_PROCESS% >nul 2>&1
timeout /t 2 >nul

echo Stopping local server...
taskkill /F /IM %SERVER_PROCESS% >nul 2>&1

echo All kiosk processes stopped.
pause

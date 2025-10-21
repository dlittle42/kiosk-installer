@echo off
title Kiosk Auto-Clean & Reboot
color 0E

set CHROME_PROCESS=chrome.exe
set SERVER_PROCESS=node.exe
set TEMP_PATH=%TEMP%

echo Stopping Chrome kiosk...
taskkill /F /IM %CHROME_PROCESS% >nul 2>&1
timeout /t 2 >nul

echo Stopping local server...
taskkill /F /IM %SERVER_PROCESS% >nul 2>&1
timeout /t 2 >nul

echo Clearing temporary files...
del /q /f /s "%TEMP_PATH%\*.*" >nul 2>&1
timeout /t 1 >nul

echo Rebooting system in 5 seconds...
timeout /t 5 >nul
shutdown /r /t 0

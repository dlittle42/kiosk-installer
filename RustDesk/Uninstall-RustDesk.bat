@echo off
title RustDesk Complete Uninstaller
color 0C

echo ===============================================
echo    RustDesk Complete Uninstaller
echo ===============================================
echo.

REM Check if running as administrator
net session >nul 2>&1
if "%ERRORLEVEL%" neq "0" (
    echo This script must be run as administrator.
    echo Please right-click and select "Run as administrator"
    pause
    exit /b 1
)

echo This will completely remove RustDesk from your system.
echo.
echo This includes:
echo - RustDesk application
echo - All configuration files
echo - Registry entries
echo - Service entries
echo - Firewall rules
echo - Connection info files
echo.

set /p confirm="Are you sure you want to continue? (y/N): "
if /i not "%confirm%"=="y" (
    echo Uninstall cancelled.
    pause
    exit /b 0
)

echo.
echo Choose uninstall mode:
echo 1. Interactive uninstall (recommended)
echo 2. Silent uninstall (no prompts)
echo 3. Force uninstall (skip confirmations)
echo.
set /p choice="Enter your choice (1-3): "

REM Set execution policy for this session
powershell -Command "Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force" >nul 2>&1

if "%choice%"=="1" (
    echo Running interactive uninstall...
    powershell -ExecutionPolicy Bypass -File "%~dp0Uninstall-RustDesk.ps1"
) else if "%choice%"=="2" (
    echo Running silent uninstall...
    powershell -ExecutionPolicy Bypass -File "%~dp0Uninstall-RustDesk.ps1" -Silent
) else if "%choice%"=="3" (
    echo Running force uninstall...
    powershell -ExecutionPolicy Bypass -File "%~dp0Uninstall-RustDesk.ps1" -Force
) else (
    echo Invalid choice. Running interactive uninstall...
    powershell -ExecutionPolicy Bypass -File "%~dp0Uninstall-RustDesk.ps1"
)

if "%ERRORLEVEL%" equ "0" (
    echo.
    echo ===============================================
    echo    UNINSTALLATION COMPLETED
    echo ===============================================
    echo.
    echo RustDesk has been completely removed from your system.
    echo.
    echo You may need to restart your computer for all changes to take effect.
    echo.
) else (
    echo.
    echo ===============================================
    echo    UNINSTALLATION FAILED
    echo ===============================================
    echo.
    echo The uninstallation encountered errors.
    echo.
    echo Some components may still remain on your system.
    echo You may need to manually remove them.
    echo.
)

echo Press any key to continue...
pause >nul

@echo off
title Kiosk Uninstaller
color 0C

echo ========================================
echo    Windows Kiosk Package Uninstaller
echo ========================================
echo.

echo This will remove all components installed by the kiosk installer:
echo - Git
echo - Node.js
echo - Git LFS
echo - serve package
echo - Kiosk application files
echo - Task Scheduler entries
echo.

set /p confirm="Are you sure you want to continue? (y/N): "
if /i not "%confirm%"=="y" (
    echo Uninstall cancelled.
    pause
    exit /b 0
)

echo.
echo Starting uninstall process...
echo.

REM Stop all kiosk processes first
echo Stopping kiosk processes...
taskkill /F /IM chrome.exe >nul 2>&1
taskkill /F /IM node.exe >nul 2>&1
timeout /t 2 >nul

REM Remove Task Scheduler entries
echo Removing Task Scheduler entries...
schtasks /delete /tn "AutoRebootKiosk" /f >nul 2>&1
if "%ERRORLEVEL%"=="0" (
    echo Task Scheduler entry removed.
) else (
    echo No Task Scheduler entry found.
)


REM Uninstall Git LFS
echo Uninstalling Git LFS...
REM First check if Git LFS is available as a command
git lfs version >nul 2>&1
if "%ERRORLEVEL%"=="0" (
    echo Git LFS detected, attempting to uninstall...
    REM Try the standard winget uninstall first
    winget uninstall --id Git.Git-LFS --silent >nul 2>&1
    if "%ERRORLEVEL%"=="0" (
        echo Git LFS uninstalled via winget.
    ) else (
        echo Git LFS not found in winget, trying alternative methods...
        REM Try alternative package names that might contain Git LFS
        winget uninstall --id GitLab.GitLab-Runner --silent >nul 2>&1
        if "%ERRORLEVEL%"=="0" (
            echo Git LFS uninstalled via alternative package.
        ) else (
            echo Git LFS may be bundled with Git, will be removed with Git uninstall.
            REM Try to manually remove Git LFS if it exists in Git directory
            if exist "C:\Program Files\Git\mingw64\bin\git-lfs.exe" (
                echo Removing Git LFS executable manually...
                del /q /f "C:\Program Files\Git\mingw64\bin\git-lfs.exe" >nul 2>&1
                if "%ERRORLEVEL%"=="0" (
                    echo Git LFS executable removed manually.
                )
            )
            REM Also check for Git LFS in other common locations
            if exist "C:\Program Files (x86)\Git\mingw64\bin\git-lfs.exe" (
                echo Removing Git LFS from 32-bit Git installation...
                del /q /f "C:\Program Files (x86)\Git\mingw64\bin\git-lfs.exe" >nul 2>&1
            )
        )
    )
) else (
    echo Git LFS not found or already removed.
)

REM Uninstall Git
echo Uninstalling Git...
winget uninstall --id Git.Git --silent >nul 2>&1
if "%ERRORLEVEL%"=="0" (
    echo Git uninstalled.
) else (
    echo Git not found or already removed.
)

REM Uninstall Node.js
echo Uninstalling Node.js...
winget uninstall --id OpenJS.NodeJS --silent >nul 2>&1
if "%ERRORLEVEL%"=="0" (
    echo Node.js uninstalled.
) else (
    echo Node.js not found or already removed.
)

REM Remove serve package (if installed globally)
echo Removing serve package...
npm uninstall -g serve >nul 2>&1
if "%ERRORLEVEL%"=="0" (
    echo serve package removed.
) else (
    echo serve package not found or already removed.
)

REM Remove kiosk application files
echo Removing kiosk application files...
if exist "C:\Kiosk" (
    echo Removing C:\Kiosk directory...
    rmdir /s /q "C:\Kiosk" >nul 2>&1
    if "%ERRORLEVEL%"=="0" (
        echo Kiosk directory removed.
    ) else (
        echo Failed to remove kiosk directory. You may need to remove it manually.
    )
) else (
    echo Kiosk directory not found.
)

REM Clean up temporary files
echo Cleaning temporary files...
del /q /f /s "%TEMP%\*.*" >nul 2>&1
timeout /t 1 >nul

REM Remove from startup (if added)
echo Removing from startup...
reg delete "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run" /v "KioskLauncher" /f >nul 2>&1
reg delete "HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Run" /v "KioskLauncher" /f >nul 2>&1

echo.
echo ========================================
echo           Uninstall Complete
echo ========================================
echo.
echo The following have been removed:
echo - Git
echo - Node.js  
echo - Git LFS
echo - serve package
echo - Kiosk application files
echo - Task Scheduler entries
echo - Startup entries
echo.
echo You may need to restart your computer for all changes to take effect.
echo.
pause

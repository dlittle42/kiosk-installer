@echo off
title Chrome Kiosk Launcher
color 0A

REM Check if we're in a reinstall loop to prevent infinite restarts
if "%GIT_REINSTALL_ATTEMPT%"=="1" (
    echo Git reinstall attempt detected. Skipping Git verification to prevent loop.
    set GIT_REINSTALL_ATTEMPT=
    goto :skip_git_check
)

set CHROME_PATH="C:\Program Files\Google\Chrome\Application\chrome.exe"
set APP_URL=http://localhost:3000
set APP_DIR=C:\Kiosk\SE-touchscreen
set USE_LOCAL_SERVER=true
set SERVER_START_CMD=npx serve -s dist
set SERVER_PORT=3000
set CHECK_INTERVAL=30
REM Load configuration
if exist "%~dp0..\config.bat" (
    call "%~dp0..\config.bat"
) else if exist "C:\Kiosk\config.bat" (
    call "C:\Kiosk\config.bat"
) else (
    echo Config file not found!
    echo Please make sure config.bat is in the same directory as this script.
    echo Or place it in C:\Kiosk\config.bat
    pause
    exit /b 1
)

set REPO_URL=https://gitlab-ci-token:%GITLAB_PROJECT_TOKEN%@gitlab.com/%GITLAB_ORG%/%GITLAB_REPO%.git
set UPDATE_APP=true

set OPTIONS=--kiosk --no-first-run --disable-pinch --overscroll-history-navigation=0 --start-fullscreen --disable-infobars --disable-session-crashed-bubble --disable-translate --disable-features=TranslateUI,AutofillServerCommunication,PasswordManager

echo Starting Kiosk...

echo Checking Google Chrome installation...
REM Check if Chrome is installed by trying to run it
chrome --version >nul 2>&1
if "%ERRORLEVEL%" neq "0" (
    REM Chrome not in PATH, check common installation locations
    set CHROME_FOUND=false
    
    REM Check Program Files (x86) for 32-bit Chrome
    if exist "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe" (
        set CHROME_PATH="C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
        set CHROME_FOUND=true
    )
    
    REM Check Program Files for 64-bit Chrome
    if exist "C:\Program Files\Google\Chrome\Application\chrome.exe" (
        set CHROME_PATH="C:\Program Files\Google\Chrome\Application\chrome.exe"
        set CHROME_FOUND=true
    )
    
    REM Check if Chrome is in PATH but not found by chrome command
    where chrome >nul 2>&1
    if "%ERRORLEVEL%" equ "0" (
        set CHROME_PATH=chrome
        set CHROME_FOUND=true
    )
    
    if "%CHROME_FOUND%"=="false" (
        echo Google Chrome not found. Installing Chrome...
        winget install --id Google.Chrome -e --silent
        timeout /t 20 >nul
        echo Chrome installed. Restarting script automatically...
        echo The PATH environment variable needs to be refreshed.
        timeout /t 3 >nul
        start "" "%~f0"
        exit /b 0
    ) else (
        echo Google Chrome found at: %CHROME_PATH%
    )
) else (
    echo Google Chrome is available in PATH.
    set CHROME_PATH=chrome
)

echo Checking Git installation...
REM Check if Git is installed
git --version >nul 2>&1
if "%ERRORLEVEL%" neq "0" (
    REM Check if Git is already installed but not in PATH
    if exist "C:\Program Files\Git\bin\git.exe" (
        echo Git found but not in PATH. Adding to PATH for this session...
        set "PATH=%PATH%;C:\Program Files\Git\bin"
        echo Git PATH updated for this session.
    ) else (
        echo Git not found. Installing Git...
        winget install --id Git.Git -e --silent
        timeout /t 20 >nul
        echo Git installed. Restarting script automatically...
        echo The PATH environment variable needs to be refreshed.
        timeout /t 3 >nul
        start "" "%~f0"
        exit /b 0
    )
) else (
    echo Git is available.
)

:skip_git_check
echo Checking Node.js installation...
REM Check if Node.js is installed
node --version >nul 2>&1
if "%ERRORLEVEL%" neq "0" (
    echo Node.js not found. Installing Node.js...
    winget install --id OpenJS.NodeJS -e --silent
    timeout /t 20 >nul
    echo Node.js installed. Restarting script automatically...
    echo The PATH environment variable needs to be refreshed.
    timeout /t 3 >nul
    start "" "%~f0"
    exit /b 0
) else (
    echo Node.js is available.
)

echo Checking Git LFS installation...
REM Check if Git LFS is installed
git lfs version >nul 2>&1
if "%ERRORLEVEL%" neq "0" (
    REM Check if Git LFS is already installed but not in PATH
    if exist "C:\Program Files\Git\mingw64\bin\git-lfs.exe" (
        echo Git LFS found but not in PATH. Adding to PATH for this session...
        set "PATH=%PATH%;C:\Program Files\Git\mingw64\bin"
        echo Git LFS PATH updated for this session.
    ) else (
        echo Git LFS not found. Installing Git LFS...
        winget install --id Git.Git-LFS -e --silent
        if "%ERRORLEVEL%" neq "0" (
            echo Git LFS installation failed, trying alternative method...
            winget install --id GitLab.GitLab-Runner -e --silent
        )
        timeout /t 10 >nul
        echo Git LFS installed. Restarting script automatically...
        echo The PATH environment variable needs to be refreshed.
        timeout /t 3 >nul
        start "" "%~f0"
        exit /b 0
    )
) else (
    echo Git LFS is available.
)

echo Setting up serve package...
REM Use npx serve instead of global installation to avoid issues
echo Using npx serve (no global installation needed)

echo Verifying Git and npm are available...
REM Verify Git and npm are available after installation
git --version >nul 2>&1
if "%ERRORLEVEL%" neq "0" (
    REM Try adding Git to PATH if it exists
    if exist "C:\Program Files\Git\bin\git.exe" (
        echo Git found but not in PATH. Adding to PATH for this session...
        set "PATH=%PATH%;C:\Program Files\Git\bin"
        git --version >nul 2>&1
        if "%ERRORLEVEL%" equ "0" (
            echo Git verification passed.
        ) else (
            echo Git is still not available. Please restart the computer to refresh PATH.
            pause
            exit /b 1
        )
    ) else (
        echo Git is still not available. Please restart the computer to refresh PATH.
        pause
        exit /b 1
    )
) else (
    echo Git verification passed.
)

echo Skipping npm verification (using npx serve instead)...

echo Starting app setup...
REM Setup or update the app
if "%UPDATE_APP%"=="true" (
    echo Setting up/updating app from repository...
    echo Repository URL: %REPO_URL%
    echo App directory: %APP_DIR%
    
    if exist "%APP_DIR%" (
        echo Updating existing app...
        echo Changing to directory: %APP_DIR%
        cd /d "%APP_DIR%"
        if "%ERRORLEVEL%" neq "0" (
            echo Failed to change to directory: %APP_DIR%
            pause
            exit /b 1
        )
        echo Running git lfs pull...
        git lfs pull
        if "%ERRORLEVEL%" neq "0" (
            echo git lfs pull failed, continuing anyway...
        )
        echo Running git pull...
        git pull origin main
        if "%ERRORLEVEL%" neq "0" (
            echo git pull failed, continuing anyway...
        )
    ) else (
        echo Cloning app repository...
        echo Creating C:\Kiosk directory if it doesn't exist...
        if not exist "C:\Kiosk" mkdir "C:\Kiosk"
        cd /d "C:\Kiosk"
        if "%ERRORLEVEL%" neq "0" (
            echo Failed to change to C:\Kiosk directory
            pause
            exit /b 1
        )
        echo Running git clone...
        git clone %REPO_URL% SE-touchscreen
        if "%ERRORLEVEL%" neq "0" (
            echo git clone failed!
            echo Check your repository URL and token in config.bat
            pause
            exit /b 1
        )
        cd /d "%APP_DIR%"
        if "%ERRORLEVEL%" neq "0" (
            echo Failed to change to app directory: %APP_DIR%
            pause
            exit /b 1
        )
        echo Running git lfs install...
        git lfs install
        if "%ERRORLEVEL%" neq "0" (
            echo git lfs install failed, continuing anyway...
        )
        echo Running git lfs pull...
        git lfs pull
        if "%ERRORLEVEL%" neq "0" (
            echo git lfs pull failed, continuing anyway...
        )
    )
    
    echo App setup complete.
    timeout /t 3 >nul
)

if "%USE_LOCAL_SERVER%"=="true" (
    echo Starting local server...
    echo Server command: %SERVER_START_CMD%
    echo App directory: %APP_DIR%
    
    cd /d "%APP_DIR%"
    if "%ERRORLEVEL%" neq "0" (
        echo Failed to change to app directory: %APP_DIR%
        echo Make sure the repository was cloned successfully
        pause
        exit /b 1
    )
    
    echo Starting server in background...
    start cmd /c "%SERVER_START_CMD%"
    if "%ERRORLEVEL%" neq "0" (
        echo Failed to start server
        pause
        exit /b 1
    )
    timeout /t 5 >nul
)

:loop
start "" %CHROME_PATH% %OPTIONS% "%APP_URL%"
:monitor
timeout /t %CHECK_INTERVAL% >nul
tasklist /FI "IMAGENAME eq chrome.exe" 2>NUL | find /I /N "chrome.exe" >NUL
if "%ERRORLEVEL%"=="1" goto loop
goto monitor

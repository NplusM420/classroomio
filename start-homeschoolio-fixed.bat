@echo off
setlocal enabledelayedexpansion

echo ============================================
echo       HomeschoolIO Development Server
echo    AI-Powered Kindergarten Learning Platform
echo ============================================
echo.

REM Find Node.js installation
set NODE_EXE=
set NODE_FOUND=0

echo Searching for Node.js installation...

REM Try PATH first
echo Testing: node --version
node --version >nul 2>&1
if not errorlevel 1 (
    set NODE_EXE=node
    set NODE_FOUND=1
    echo ✅ SUCCESS: Node.js found in PATH
    node --version
) else (
    echo ❌ Node.js not found in PATH, checking common locations...
    
    REM Check common installation paths
    set PATHS[0]="C:\Program Files\nodejs\node.exe"
    set PATHS[1]="C:\Program Files (x86)\nodejs\node.exe"
    set PATHS[2]="%USERPROFILE%\AppData\Local\Programs\nodejs\node.exe"
    set PATHS[3]="%LOCALAPPDATA%\Programs\nodejs\node.exe"
    
    for /l %%i in (0,1,3) do (
        set "currentPath=!PATHS[%%i]!"
        echo Checking: !currentPath!
        if exist !currentPath! (
            !currentPath! --version >nul 2>&1
            if not errorlevel 1 (
                set NODE_EXE=!currentPath!
                set NODE_FOUND=1
                echo ✅ Found Node.js at: !currentPath!
                !currentPath! --version
                goto :found_node
            ) else (
                echo ❌ Cannot execute: !currentPath!
            )
        ) else (
            echo ❌ Not found: !currentPath!
        )
    )
)

:found_node
if %NODE_FOUND%==0 (
    echo.
    echo ❌ ERROR: Node.js not found in any location!
    echo.
    echo Please install Node.js from https://nodejs.org/
    echo After installation, restart Command Prompt and try again.
    echo.
    pause
    exit /b 1
)

echo.
echo Using Node.js: %NODE_EXE%

REM Find npm
set NPM_EXE=npm
if not "%NODE_EXE%"=="node" (
    for %%F in (%NODE_EXE%) do set NODE_DIR=%%~dpF
    if exist "!NODE_DIR!npm.cmd" (
        set NPM_EXE="!NODE_DIR!npm.cmd"
    ) else if exist "!NODE_DIR!npm.exe" (
        set NPM_EXE="!NODE_DIR!npm.exe"
    )
)

echo Using npm: %NPM_EXE%

REM Navigate to dashboard directory
if not exist "apps\dashboard" (
    echo ❌ ERROR: Dashboard directory not found
    echo Please run this script from the classroomio root directory
    pause
    exit /b 1
)

cd apps\dashboard
echo 📁 Working directory: %cd%

REM Check package.json
if not exist "package.json" (
    echo ❌ ERROR: package.json not found
    pause
    exit /b 1
)

REM Install dependencies if needed
echo.
echo 📦 Checking dependencies...
if not exist "node_modules" (
    echo Installing dependencies with --legacy-peer-deps...
    %NPM_EXE% install --legacy-peer-deps
    if errorlevel 1 (
        echo ❌ ERROR: Failed to install dependencies
        pause
        exit /b 1
    )
    echo ✅ Dependencies installed!
) else (
    echo ✅ Dependencies already installed
)

REM Start the server
echo.
echo 🚀 Starting HomeschoolIO development server...
echo Server will be available at: http://localhost:5173
echo Press Ctrl+C to stop the server
echo.

echo Starting with npm run dev...
%NPM_EXE% run dev

if errorlevel 1 (
    echo.
    echo ❌ ERROR: Failed to start development server
    echo.
    echo Debug information:
    echo - Node.js: %NODE_EXE%
    echo - npm: %NPM_EXE%
    echo - Working directory: %cd%
    pause
    exit /b 1
)
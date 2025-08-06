@echo off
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
node --version >nul 2>&1
if not errorlevel 1 (
    set NODE_EXE=node
    set NODE_FOUND=1
    echo ✅ Found Node.js in PATH
    node --version
) else (
    echo ⚠️  Node.js not found in PATH, searching common locations...
    
    REM Check common installation paths
    if exist "C:\Program Files\nodejs\node.exe" (
        set NODE_EXE="C:\Program Files\nodejs\node.exe"
        set NODE_FOUND=1
        echo ✅ Found Node.js at: C:\Program Files\nodejs\node.exe
    ) else if exist "C:\Program Files (x86)\nodejs\node.exe" (
        set NODE_EXE="C:\Program Files (x86)\nodejs\node.exe"
        set NODE_FOUND=1
        echo ✅ Found Node.js at: C:\Program Files (x86)\nodejs\node.exe
    ) else if exist "%USERPROFILE%\AppData\Local\Programs\nodejs\node.exe" (
        set NODE_EXE="%USERPROFILE%\AppData\Local\Programs\nodejs\node.exe"
        set NODE_FOUND=1
        echo ✅ Found Node.js at: %USERPROFILE%\AppData\Local\Programs\nodejs\node.exe
    )
)

if %NODE_FOUND%==0 (
    echo ❌ ERROR: Node.js not found!
    echo.
    echo Please check:
    echo 1. Node.js is installed from https://nodejs.org/
    echo 2. Node.js is in your system PATH
    echo 3. Restart Command Prompt after installing Node.js
    echo.
    pause
    exit /b 1
)

echo Using Node.js: %NODE_EXE%
%NODE_EXE% --version

REM Navigate to dashboard directory
cd apps\dashboard
echo Current directory: %cd%
echo.

REM Check if package.json exists
if not exist "package.json" (
    echo ERROR: package.json not found. Are you in the right directory?
    pause
    exit /b 1
)

REM Install dependencies if needed
echo Checking dependencies...
if not exist "node_modules" (
    echo Installing dependencies with legacy peer deps...
    npm install --legacy-peer-deps
    if errorlevel 1 (
        echo ERROR: Failed to install dependencies
        pause
        exit /b 1
    )
)

REM Find npm (should be in same directory as node)
set NPM_EXE=npm
if not "%NODE_EXE%"=="node" (
    set NPM_EXE=%NODE_EXE:node.exe=npm.cmd%
    if not exist %NPM_EXE% (
        set NPM_EXE=%NODE_EXE:node.exe=npm.exe%
    )
    if not exist %NPM_EXE% (
        set NPM_EXE=npm
    )
)

echo Using npm: %NPM_EXE%

REM Install dependencies if needed
echo Checking dependencies...
if not exist "node_modules" (
    echo Installing dependencies with legacy peer deps...
    %NPM_EXE% install --legacy-peer-deps
    if errorlevel 1 (
        echo ERROR: Failed to install dependencies
        pause
        exit /b 1
    )
)

REM Check if vite is accessible
echo Checking Vite installation...
if exist "node_modules\.bin\vite.cmd" (
    echo ✅ Vite found
) else (
    echo Vite not found, installing...
    %NPM_EXE% install vite --save-dev --legacy-peer-deps
)

echo.
echo 🚀 Starting HomeschoolIO development server...
echo Server will be available at: http://localhost:5173
echo Press Ctrl+C to stop the server
echo.

REM Try multiple startup methods
echo Method 1: npm run dev...
%NPM_EXE% run dev
if errorlevel 1 (
    echo.
    echo Method 2: Direct vite command...
    if exist "node_modules\.bin\vite.cmd" (
        "node_modules\.bin\vite.cmd" dev --port 5173
    ) else if exist "node_modules\vite\bin\vite.js" (
        %NODE_EXE% "node_modules\vite\bin\vite.js" dev --port 5173
    ) else (
        echo Vite executable not found
        echo.
        echo ERROR: Could not start development server
        echo Please check the logs above for errors
        pause
        exit /b 1
    )
)
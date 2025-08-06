@echo off
echo ============================================
echo       HomeschoolIO Development Server
echo ============================================
echo.

REM Navigate to dashboard directory
if not exist "apps\dashboard" (
    echo ERROR: apps\dashboard directory not found!
    echo Current directory: %cd%
    echo Please run this from the classroomio root directory
    pause
    exit /b 1
)

cd apps\dashboard
echo Changed to: %cd%

REM Test Node.js
echo.
echo Testing Node.js...
node --version
if errorlevel 1 (
    echo ERROR: Node.js not found or not working
    echo Please install Node.js from https://nodejs.org/
    pause
    exit /b 1
)

REM Test npm
echo.
echo Testing npm...
npm --version
if errorlevel 1 (
    echo ERROR: npm not found or not working
    pause
    exit /b 1
)

REM Check package.json
if not exist "package.json" (
    echo ERROR: package.json not found in current directory
    echo Current directory: %cd%
    pause
    exit /b 1
)

REM Install dependencies if needed
echo.
echo Checking dependencies...
if not exist "node_modules" (
    echo Installing dependencies...
    npm install --legacy-peer-deps
    if errorlevel 1 (
        echo ERROR: npm install failed
        pause
        exit /b 1
    )
    echo Dependencies installed successfully
) else (
    echo Dependencies already installed
)

REM Start server
echo.
echo Starting development server...
echo Server will be available at: http://localhost:5173
echo Press Ctrl+C to stop the server
echo.

npm run dev
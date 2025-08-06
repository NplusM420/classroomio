@echo off
echo Testing Node.js Detection...
echo.

REM Try PATH first
echo Testing: node --version
node --version
if not errorlevel 1 (
    echo ✅ SUCCESS: Node.js found in PATH
    goto :found
) else (
    echo ❌ Node.js not in PATH
)

echo.
echo Testing common installation paths:

REM Test common paths
if exist "C:\Program Files\nodejs\node.exe" (
    echo ✅ Found: C:\Program Files\nodejs\node.exe
    "C:\Program Files\nodejs\node.exe" --version
    goto :found
) else (
    echo ❌ Not found: C:\Program Files\nodejs\node.exe
)

if exist "C:\Program Files (x86)\nodejs\node.exe" (
    echo ✅ Found: C:\Program Files (x86)\nodejs\node.exe  
    "C:\Program Files (x86)\nodejs\node.exe" --version
    goto :found
) else (
    echo ❌ Not found: C:\Program Files (x86)\nodejs\node.exe
)

if exist "%USERPROFILE%\AppData\Local\Programs\nodejs\node.exe" (
    echo ✅ Found: %USERPROFILE%\AppData\Local\Programs\nodejs\node.exe
    "%USERPROFILE%\AppData\Local\Programs\nodejs\node.exe" --version
    goto :found
) else (
    echo ❌ Not found: %USERPROFILE%\AppData\Local\Programs\nodejs\node.exe
)

echo.
echo ❌ ERROR: Node.js not found in any common location
echo Please install Node.js from https://nodejs.org/
pause
exit /b 1

:found
echo.
echo ✅ Node.js detection successful!
echo You can now try running the main startup script.
pause
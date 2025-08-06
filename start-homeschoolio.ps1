# HomeschoolIO Development Server Startup Script
# AI-Powered Kindergarten Learning Platform

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "      HomeschoolIO Development Server" -ForegroundColor Cyan  
Write-Host "   AI-Powered Kindergarten Learning Platform" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host

# Function to find Node.js installation
function Find-NodeJS {
    # Common Node.js installation paths
    $possiblePaths = @(
        "${env:ProgramFiles}\nodejs\node.exe",
        "${env:ProgramFiles(x86)}\nodejs\node.exe", 
        "${env:USERPROFILE}\AppData\Local\Programs\nodejs\node.exe",
        "${env:APPDATA}\npm\node.exe",
        "C:\Program Files\nodejs\node.exe",
        "C:\Program Files (x86)\nodejs\node.exe",
        "${env:LOCALAPPDATA}\Programs\nodejs\node.exe"
    )
    
    # First try the PATH
    try {
        $nodeVersion = & node --version 2>$null
        if ($nodeVersion) {
            Write-Host "✅ Found Node.js in PATH: $nodeVersion" -ForegroundColor Green
            return "node"
        }
    } catch { }
    
    # Search common installation paths
    foreach ($path in $possiblePaths) {
        if (Test-Path $path) {
            try {
                $nodeVersion = & $path --version 2>$null
                Write-Host "✅ Found Node.js at: $path" -ForegroundColor Green
                Write-Host "   Version: $nodeVersion" -ForegroundColor Green
                return $path
            } catch { }
        }
    }
    
    # Search using where command
    try {
        $wherePath = where.exe node 2>$null
        if ($wherePath -and (Test-Path $wherePath)) {
            $nodeVersion = & $wherePath --version 2>$null
            Write-Host "✅ Found Node.js via where: $wherePath" -ForegroundColor Green  
            Write-Host "   Version: $nodeVersion" -ForegroundColor Green
            return $wherePath
        }
    } catch { }
    
    # Search using Get-Command
    try {
        $cmdPath = (Get-Command node -ErrorAction SilentlyContinue).Source
        if ($cmdPath -and (Test-Path $cmdPath)) {
            $nodeVersion = & $cmdPath --version 2>$null
            Write-Host "✅ Found Node.js via Get-Command: $cmdPath" -ForegroundColor Green
            Write-Host "   Version: $nodeVersion" -ForegroundColor Green  
            return $cmdPath
        }
    } catch { }
    
    return $null
}

# Find and validate Node.js
Write-Host "🔍 Searching for Node.js installation..." -ForegroundColor Yellow
$nodePath = Find-NodeJS

if (-not $nodePath) {
    Write-Host "❌ ERROR: Node.js not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please check:" -ForegroundColor Yellow
    Write-Host "1. Node.js is installed from https://nodejs.org/" -ForegroundColor White
    Write-Host "2. Node.js is in your system PATH" -ForegroundColor White
    Write-Host "3. Restart PowerShell after installing Node.js" -ForegroundColor White
    Write-Host ""
    Write-Host "Common Node.js locations to check:" -ForegroundColor Yellow
    Write-Host "- C:\Program Files\nodejs\node.exe" -ForegroundColor White
    Write-Host "- C:\Program Files `(x86`)\nodejs\node.exe" -ForegroundColor White
    Write-Host "- $env:LOCALAPPDATA\Programs\nodejs\node.exe" -ForegroundColor White
    Write-Host ""
    Read-Host "Press Enter to exit"
    exit 1
}

# Check Node.js version
try {
    $nodeVersion = & $nodePath --version
    $versionNumber = $nodeVersion -replace 'v', '' -split '\.' | Select-Object -First 2 -Join '.'
    if ([double]$versionNumber -lt 18.19) {
        Write-Host "⚠️  WARNING: Node.js version may be too old. Recommended: v18.19.0 or higher" -ForegroundColor Yellow
        Write-Host "   Current version: $nodeVersion" -ForegroundColor Yellow
    }
} catch {
    Write-Host "⚠️  WARNING: Could not determine Node.js version" -ForegroundColor Yellow
}

# Navigate to dashboard directory
$dashboardPath = Join-Path $PWD "apps\dashboard"
if (-not (Test-Path $dashboardPath)) {
    Write-Host "ERROR: Dashboard directory not found at $dashboardPath" -ForegroundColor Red
    Write-Host "Please run this script from the classroomio root directory" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

Set-Location $dashboardPath
Write-Host "Current directory: $PWD" -ForegroundColor Green
Write-Host

# Check if package.json exists
if (-not (Test-Path "package.json")) {
    Write-Host "ERROR: package.json not found in current directory" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Find npm (should be in same directory as node)
$npmPath = $nodePath -replace 'node\.exe$', 'npm.cmd'
if (-not (Test-Path $npmPath)) {
    $npmPath = $nodePath -replace 'node\.exe$', 'npm'
}
if (-not (Test-Path $npmPath)) {
    # Try global npm
    try {
        $npmPath = (Get-Command npm -ErrorAction SilentlyContinue).Source
        if (-not $npmPath) { $npmPath = "npm" }
    } catch {
        $npmPath = "npm"
    }
}

Write-Host "📦 Using npm at: $npmPath" -ForegroundColor Green

# Install dependencies if needed
Write-Host "Checking dependencies..." -ForegroundColor Yellow
if (-not (Test-Path "node_modules")) {
    Write-Host "Installing dependencies with legacy peer deps..." -ForegroundColor Yellow
    & $npmPath install --legacy-peer-deps
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR: Failed to install dependencies" -ForegroundColor Red
        Read-Host "Press Enter to exit"
        exit 1
    }
    Write-Host "Dependencies installed successfully!" -ForegroundColor Green
} else {
    Write-Host "Dependencies already installed." -ForegroundColor Green
}

# Check Vite installation
Write-Host "Checking Vite installation..." -ForegroundColor Yellow
$viteExists = Test-Path "node_modules\.bin\vite.cmd"
if (-not $viteExists) {
    Write-Host "Vite not found, installing..." -ForegroundColor Yellow
    & $npmPath install vite --save-dev --legacy-peer-deps
}

Write-Host
Write-Host "🚀 Starting HomeschoolIO development server..." -ForegroundColor Cyan
Write-Host "Server will be available at: http://localhost:5173" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop the server" -ForegroundColor Yellow
Write-Host

# Try different startup methods with detected paths
Write-Host "Method 1: Using npm run dev..." -ForegroundColor Yellow
try {
    & $npmPath run dev
    exit 0
} catch {
    Write-Host "Method 1 failed, trying Method 2..." -ForegroundColor Yellow
}

Write-Host "Method 2: Direct vite via node_modules..." -ForegroundColor Yellow
$viteCmd = "node_modules\.bin\vite.cmd"
if (Test-Path $viteCmd) {
    try {
        & $viteCmd dev --port 5173
        exit 0
    } catch {
        Write-Host "Method 2 failed, trying Method 3..." -ForegroundColor Yellow
    }
} else {
    Write-Host "Vite command not found at $viteCmd" -ForegroundColor Yellow
}

Write-Host "Method 3: Direct node execution..." -ForegroundColor Yellow
$viteJs = "node_modules\vite\bin\vite.js"
if (Test-Path $viteJs) {
    try {
        & $nodePath $viteJs dev --port 5173
        exit 0
    } catch {
        Write-Host "Method 3 failed, trying Method 4..." -ForegroundColor Yellow
    }
} else {
    Write-Host "Vite JS not found at $viteJs" -ForegroundColor Yellow
}

Write-Host "Method 4: Using npx with detected node..." -ForegroundColor Yellow
$npxPath = $nodePath -replace 'node\.exe$', 'npx.cmd'
if (Test-Path $npxPath) {
    try {
        & $npxPath vite dev --port 5173
        exit 0
    } catch {
        Write-Host "Method 4 failed" -ForegroundColor Yellow
    }
}

Write-Host "❌ ERROR: All startup methods failed!" -ForegroundColor Red
Write-Host ""
Write-Host "Debug information:" -ForegroundColor Yellow
Write-Host "- Node.js: $nodePath" -ForegroundColor White
Write-Host "- npm: $npmPath" -ForegroundColor White
Write-Host "- Working directory: $PWD" -ForegroundColor White
Write-Host "- package.json exists: $(Test-Path 'package.json')" -ForegroundColor White
Write-Host "- node_modules exists: $(Test-Path 'node_modules')" -ForegroundColor White
Write-Host ""
Read-Host "Press Enter to exit"
exit 1
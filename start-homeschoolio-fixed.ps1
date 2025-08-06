# HomeschoolIO Development Server Startup Script
# AI-Powered Kindergarten Learning Platform

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "      HomeschoolIO Development Server" -ForegroundColor Cyan  
Write-Host "   AI-Powered Kindergarten Learning Platform" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host

# Simple Node.js detection
$nodePath = $null
$npmPath = $null

Write-Host "🔍 Searching for Node.js..." -ForegroundColor Yellow

# Method 1: Try PATH first
try {
    $nodeVersion = node --version 2>$null
    if ($LASTEXITCODE -eq 0 -and $nodeVersion) {
        $nodePath = "node"
        Write-Host "✅ Found Node.js in PATH: $nodeVersion" -ForegroundColor Green
    }
} catch { 
    Write-Host "❌ Node.js not found in PATH" -ForegroundColor Red
}

# Method 2: Check common paths if not found in PATH
if (-not $nodePath) {
    $commonPaths = @(
        "C:\Program Files\nodejs\node.exe",
        "${env:ProgramFiles(x86)}\nodejs\node.exe",
        "$env:USERPROFILE\AppData\Local\Programs\nodejs\node.exe",
        "$env:LOCALAPPDATA\Programs\nodejs\node.exe"
    )
    
    foreach ($path in $commonPaths) {
        Write-Host "Checking: $path" -ForegroundColor Yellow
        if (Test-Path $path) {
            try {
                $nodeVersion = & $path --version 2>$null
                if ($LASTEXITCODE -eq 0 -and $nodeVersion) {
                    $nodePath = $path
                    Write-Host "✅ Found Node.js at: $path" -ForegroundColor Green
                    Write-Host "   Version: $nodeVersion" -ForegroundColor Green
                    break
                }
            } catch {
                Write-Host "❌ Failed to execute: $path" -ForegroundColor Red
            }
        } else {
            Write-Host "❌ Not found: $path" -ForegroundColor Red
        }
    }
}

# Exit if Node.js not found
if (-not $nodePath) {
    Write-Host ""
    Write-Host "❌ ERROR: Node.js not found anywhere!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Node.js from https://nodejs.org/" -ForegroundColor Yellow
    Write-Host "After installation, restart PowerShell and try again." -ForegroundColor Yellow
    Write-Host ""
    Read-Host "Press Enter to exit"
    exit 1
}

# Find npm
if ($nodePath -eq "node") {
    $npmPath = "npm"
} else {
    $npmDir = Split-Path $nodePath -Parent
    $npmPath = Join-Path $npmDir "npm.cmd"
    if (-not (Test-Path $npmPath)) {
        $npmPath = Join-Path $npmDir "npm.exe"
        if (-not (Test-Path $npmPath)) {
            $npmPath = "npm"  # Fallback to PATH
        }
    }
}

Write-Host "📦 Using npm: $npmPath" -ForegroundColor Green

# Navigate to dashboard directory
$dashboardPath = Join-Path $PWD "apps\dashboard"
if (-not (Test-Path $dashboardPath)) {
    Write-Host "❌ ERROR: Dashboard directory not found at $dashboardPath" -ForegroundColor Red
    Write-Host "Please run this script from the classroomio root directory" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

Set-Location $dashboardPath
Write-Host "📁 Working directory: $PWD" -ForegroundColor Green

# Check package.json
if (-not (Test-Path "package.json")) {
    Write-Host "❌ ERROR: package.json not found" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Install dependencies if needed
Write-Host ""
Write-Host "📦 Checking dependencies..." -ForegroundColor Yellow
if (-not (Test-Path "node_modules")) {
    Write-Host "Installing dependencies with --legacy-peer-deps..." -ForegroundColor Yellow
    try {
        if ($npmPath -eq "npm") {
            npm install --legacy-peer-deps
        } else {
            & $npmPath install --legacy-peer-deps
        }
        if ($LASTEXITCODE -ne 0) {
            throw "npm install failed"
        }
        Write-Host "✅ Dependencies installed!" -ForegroundColor Green
    } catch {
        Write-Host "❌ ERROR: Failed to install dependencies" -ForegroundColor Red
        Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
        Read-Host "Press Enter to exit"
        exit 1
    }
} else {
    Write-Host "✅ Dependencies already installed" -ForegroundColor Green
}

# Start the server
Write-Host ""
Write-Host "🚀 Starting HomeschoolIO development server..." -ForegroundColor Cyan
Write-Host "Server will be available at: http://localhost:5173" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop the server" -ForegroundColor Yellow
Write-Host ""

# Try npm run dev first
Write-Host "Starting with npm run dev..." -ForegroundColor Yellow
try {
    if ($npmPath -eq "npm") {
        npm run dev
    } else {
        & $npmPath run dev
    }
} catch {
    Write-Host "❌ ERROR: Failed to start development server" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Debug information:" -ForegroundColor Yellow
    Write-Host "- Node.js path: $nodePath" -ForegroundColor White
    Write-Host "- npm path: $npmPath" -ForegroundColor White
    Write-Host "- Working directory: $PWD" -ForegroundColor White
    Write-Host "- package.json exists: $(Test-Path 'package.json')" -ForegroundColor White
    Write-Host "- node_modules exists: $(Test-Path 'node_modules')" -ForegroundColor White
    Read-Host "Press Enter to exit"
    exit 1
}
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "      HomeschoolIO Development Server" -ForegroundColor Cyan  
Write-Host "============================================" -ForegroundColor Cyan
Write-Host

# Navigate to correct directory
$targetDir = "apps\dashboard"
if (Test-Path $targetDir) {
    Set-Location $targetDir
    Write-Host "✅ Changed to directory: $PWD" -ForegroundColor Green
} else {
    Write-Host "❌ ERROR: Directory 'apps\dashboard' not found!" -ForegroundColor Red
    Write-Host "Current directory: $PWD" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

# Test basic commands
Write-Host ""
Write-Host "🔍 Testing Node.js..." -ForegroundColor Yellow
try {
    $nodeVersion = node --version
    Write-Host "✅ Node.js version: $nodeVersion" -ForegroundColor Green
} catch {
    Write-Host "❌ Node.js command failed" -ForegroundColor Red
    Write-Host "Make sure Node.js is installed and in your PATH" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host ""
Write-Host "🔍 Testing npm..." -ForegroundColor Yellow
try {
    $npmVersion = npm --version
    Write-Host "✅ npm version: $npmVersion" -ForegroundColor Green
} catch {
    Write-Host "❌ npm command failed" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

# Check if we have package.json
if (-not (Test-Path "package.json")) {
    Write-Host "❌ ERROR: package.json not found in current directory" -ForegroundColor Red
    Write-Host "Current directory: $PWD" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

# Install dependencies if needed
Write-Host ""
Write-Host "📦 Checking dependencies..." -ForegroundColor Yellow
if (-not (Test-Path "node_modules")) {
    Write-Host "Installing dependencies..." -ForegroundColor Yellow
    npm install --legacy-peer-deps
    if ($LASTEXITCODE -ne 0) {
        Write-Host "❌ ERROR: npm install failed" -ForegroundColor Red
        Read-Host "Press Enter to exit"
        exit 1
    }
    Write-Host "✅ Dependencies installed" -ForegroundColor Green
} else {
    Write-Host "✅ Dependencies already installed" -ForegroundColor Green
}

# Start the server
Write-Host ""
Write-Host "🚀 Starting development server..." -ForegroundColor Cyan
Write-Host "Server will be available at: http://localhost:5173" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop the server" -ForegroundColor Yellow
Write-Host ""

npm run dev
# HomeschoolIO - Quick Start Guide

## 🚀 Getting Started

### ✨ Easy Startup (Recommended)

**Step 1: Test Node.js Detection (if having issues)**
```cmd
cd "D:\Clients\AI Layer Labs\Demos\ActInc\classroomio"
.\test-node.bat
```

**Step 2: Start HomeschoolIO**
```powershell
# Option 1: PowerShell (SIMPLE & RELIABLE)
cd "D:\Clients\AI Layer Labs\Demos\ActInc\classroomio"
.\start-simple.ps1

# Option 2: Command Prompt (SIMPLE & RELIABLE)
cd "D:\Clients\AI Layer Labs\Demos\ActInc\classroomio"
.\start-simple.bat
```

**📝 Note:** These simple scripts require Node.js to be in your system PATH. If they don't work, try the advanced detection scripts:
```powershell
# Advanced detection (if simple scripts fail)
.\start-homeschoolio-fixed.ps1   # PowerShell
.\start-homeschoolio-fixed.bat   # Command Prompt
```

### 🔧 Manual Method (If scripts don't work)
```bash
# Navigate to the HomeschoolIO dashboard
cd "D:\Clients\AI Layer Labs\Demos\ActInc\classroomio\apps\dashboard"

# Install dependencies (first time only)
npm install --legacy-peer-deps

# Try these commands in order until one works:
npm run dev                           # Method 1
node_modules\.bin\vite dev --port 5173   # Method 2 (Windows)  
npx vite dev --port 5173              # Method 3
```

### ⚠️ Node.js Version Requirements
- **Minimum**: Node.js v18.19.0
- **Recommended**: Node.js v20.0.0 or higher
- **Check your version**: `node --version`

## 📍 Access Points

- **Main Application**: http://localhost:5173
- **Health Check**: http://localhost:5173/api/health

## 🎯 What's Running

- **Platform**: HomeschoolIO (AI-Powered Kindergarten Learning)
- **Primary AI Model**: qwen/qwen3-30b-a3b-instruct-2507
- **Fallback AI Model**: meta-llama/llama-4-maverick
- **Database**: Railway PostgreSQL (configured)
- **Media**: Cloudinary (configured)

## 🔧 Environment Setup

The `.env.local` file is already configured with all necessary environment variables for development. For production, you'll need to set up:

- Railway PostgreSQL database
- OpenRouter API key
- Cloudinary credentials

## 📊 Current Status

✅ Phase 1: Foundation Setup - COMPLETED
🔄 Ready for Phase 2: Core Adaptations

## 🛠️ Troubleshooting

### Common Issues & Solutions

#### 1. "'vite' is not recognized as an internal or external command"
**Solution**: Try these in order:
```bash
# Method 1: Use full path to vite
node_modules\.bin\vite dev --port 5173

# Method 2: Reinstall vite locally
npm install vite --save-dev --legacy-peer-deps

# Method 3: Use the startup scripts (recommended)
.\start-homeschoolio.ps1
```

#### 2. "Cannot find module" or "MODULE_NOT_FOUND" errors
**Solution**: Clean install dependencies:
```bash
rm -rf node_modules package-lock.json  # Or delete folders manually on Windows
npm install --legacy-peer-deps
```

#### 3. Node.js version warnings
**Current issue**: You have Node.js v18.19.0, some packages want v20+  
**Solutions**:
- **Option A**: Upgrade to Node.js v20+ (recommended)
- **Option B**: Use `--legacy-peer-deps` flag (already in our scripts)

#### 4. Port 5173 already in use
**Solution**:
```bash
# Kill any existing processes on port 5173
taskkill /f /im node.exe
# Or use a different port
npm run dev -- --port 3000
```

#### 5. Permission errors on Windows
**Solution**: Run PowerShell or Command Prompt as Administrator

#### 6. General dependency issues
**Solution**:
```bash
npm install --legacy-peer-deps --force
npm audit fix --legacy-peer-deps
```

#### 7. If nothing works
**Nuclear option**:
```bash
# Delete everything and start fresh
rm -rf node_modules package-lock.json
npm cache clean --force
npm install --legacy-peer-deps
```
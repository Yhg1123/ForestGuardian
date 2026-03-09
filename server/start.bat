@echo off
cd /d "%~dp0"

if not exist node_modules (
  echo Installing dependencies...
  npm install
  if errorlevel 1 (
    echo Install failed.
    pause
    exit /b 1
  )
)

echo Starting ForestGuardian API at http://localhost:3000
echo Press Ctrl+C or close this window to stop.
echo.
npm start

pause

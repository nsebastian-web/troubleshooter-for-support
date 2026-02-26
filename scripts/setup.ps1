# Troubleshooter for Support — PowerShell Setup Launcher
# Run this if you prefer PowerShell or have it set as your VS Code terminal.
# Requires: Git for Windows (https://git-scm.com)

Write-Host ""
Write-Host "  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host "    Troubleshooter for Support — Setup" -ForegroundColor Cyan
Write-Host "    PowerShell Launcher" -ForegroundColor Cyan
Write-Host "  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Cyan
Write-Host ""
Write-Host "    This launcher will find Git Bash and run setup.sh."
Write-Host "    Requires: Git for Windows (https://git-scm.com)"
Write-Host ""

# Locate Git Bash — check common install locations
$gitBashPaths = @(
  "C:\Program Files\Git\bin\bash.exe",
  "C:\Program Files (x86)\Git\bin\bash.exe",
  "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe"
)

$gitBash = $gitBashPaths | Where-Object { Test-Path $_ } | Select-Object -First 1

if (-not $gitBash) {
  Write-Host "  ERROR: Git Bash not found." -ForegroundColor Red
  Write-Host ""
  Write-Host "  Please install Git for Windows from: https://git-scm.com"
  Write-Host "  Then run this script again."
  Write-Host ""
  Read-Host "  Press Enter to exit"
  exit 1
}

Write-Host "    Git Bash found at: $gitBash" -ForegroundColor Green
Write-Host "    Starting setup..."
Write-Host ""

# Get the plugin root (parent of the scripts/ folder)
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$pluginRoot = Split-Path -Parent $scriptDir

# Run setup.sh via Git Bash
& $gitBash -c "cd '$($pluginRoot -replace '\\', '/')' && bash scripts/setup.sh"

Write-Host ""
Read-Host "  Press Enter to close"

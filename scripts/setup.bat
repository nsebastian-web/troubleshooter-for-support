@echo off
:: Troubleshooter for Support — Windows Setup Launcher
:: Double-click this file to run the setup script via Git Bash.
:: Requires Git for Windows: https://git-scm.com

echo.
echo  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo    Troubleshooter for Support — Setup
echo    Windows Launcher
echo  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
echo.
echo    This launcher will open Git Bash and run setup.sh.
echo    Requires: Git for Windows (https://git-scm.com)
echo.

:: Locate Git Bash — try common install paths
set "GIT_BASH="
if exist "C:\Program Files\Git\bin\bash.exe"       set "GIT_BASH=C:\Program Files\Git\bin\bash.exe"
if exist "C:\Program Files (x86)\Git\bin\bash.exe" set "GIT_BASH=C:\Program Files (x86)\Git\bin\bash.exe"

:: Also check user-scoped installs
if exist "%LOCALAPPDATA%\Programs\Git\bin\bash.exe" set "GIT_BASH=%LOCALAPPDATA%\Programs\Git\bin\bash.exe"

if "%GIT_BASH%"=="" (
  echo  ERROR: Git Bash not found in any of the standard locations.
  echo.
  echo  Please install Git for Windows from: https://git-scm.com
  echo  Then run this file again.
  echo.
  pause
  exit /b 1
)

echo    Git Bash found at: %GIT_BASH%
echo    Starting setup...
echo.

:: Run setup.sh — %~dp0 gives the directory of this .bat file
"%GIT_BASH%" -c "cd '%~dp0..' && bash scripts/setup.sh"

echo.
pause

@echo off
REM Sn1per Windows Launcher
REM Simplified launcher for Sn1per Community Edition - Windows Port

setlocal enabledelayedexpansion

REM Check if running as administrator
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [!] This script requires administrator privileges.
    echo [!] Please right-click and select "Run as administrator"
    pause
    exit /b 1
)

REM Set installation directory
set SNIPER_DIR=%~dp0
if not exist "%SNIPER_DIR%sniper.ps1" (
    echo [!] Sn1per not found in current directory.
    echo [!] Please run this from the Sn1per installation directory.
    pause
    exit /b 1
)

REM Display banner
echo.
echo                 ____               
echo     _________  /  _/___  ___  _____
echo    / ___/ __ ^\ / // __ ^\/_ \/ ___/
echo   (^__  ^) / / // // /_/ /  __/ /    
echo  /____/_/ /_/___/ .___/\___/_/     
echo                /_/                 
echo.
echo  + -- --=[https://sn1persecurity.com
echo  + -- --=[Sn1per CE Windows Launcher
echo.

REM Quick menu
echo [1] Basic Target Scan
echo [2] Web Application Scan  
echo [3] Network Discovery
echo [4] Stealth Scan
echo [5] Custom Command
echo [6] Show Help
echo [7] Exit
echo.

set /p choice="Select an option (1-7): "

if "%choice%"=="1" (
    set /p target="Enter target domain or IP: "
    if not "!target!"=="" (
        echo [*] Starting basic scan of !target!...
        powershell.exe -ExecutionPolicy Bypass -File "%SNIPER_DIR%sniper.ps1" -Target "!target!"
    ) else (
        echo [!] No target specified.
    )
) else if "%choice%"=="2" (
    set /p target="Enter web application URL: "
    if not "!target!"=="" (
        echo [*] Starting web scan of !target!...
        powershell.exe -ExecutionPolicy Bypass -File "%SNIPER_DIR%sniper.ps1" -Target "!target!" -Mode web
    ) else (
        echo [!] No target specified.
    )
) else if "%choice%"=="3" (
    set /p network="Enter network range (e.g., 192.168.1.0/24): "
    if not "!network!"=="" (
        echo [*] Starting network discovery of !network!...
        powershell.exe -ExecutionPolicy Bypass -File "%SNIPER_DIR%sniper.ps1" -Target "!network!" -Mode discover
    ) else (
        echo [!] No network specified.
    )
) else if "%choice%"=="4" (
    set /p target="Enter target domain or IP: "
    if not "!target!"=="" (
        echo [*] Starting stealth scan of !target!...
        powershell.exe -ExecutionPolicy Bypass -File "%SNIPER_DIR%sniper.ps1" -Target "!target!" -Mode stealth
    ) else (
        echo [!] No target specified.
    )
) else if "%choice%"=="5" (
    echo.
    echo Enter custom Sn1per command (without .\sniper.ps1):
    echo Example: -Target example.com -Osint -Recon
    echo.
    set /p customcmd="Command: "
    if not "!customcmd!"=="" (
        echo [*] Running custom command...
        powershell.exe -ExecutionPolicy Bypass -File "%SNIPER_DIR%sniper.ps1" !customcmd!
    ) else (
        echo [!] No command specified.
    )
) else if "%choice%"=="6" (
    powershell.exe -ExecutionPolicy Bypass -File "%SNIPER_DIR%sniper.ps1" -Help
) else if "%choice%"=="7" (
    echo [*] Exiting...
    exit /b 0
) else (
    echo [!] Invalid option selected.
)

echo.
echo [*] Operation completed.
pause

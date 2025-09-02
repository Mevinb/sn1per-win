#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Sn1per Windows Installation Script
.DESCRIPTION
    Installs Sn1per Community Edition for Windows
    Windows port of the original Linux tool by @xer0dayz - https://sn1persecurity.com
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$InstallPath = "C:\Program Files\Sn1per",
    
    [Parameter(Mandatory=$false)]
    [switch]$SkipDependencies,
    
    [Parameter(Mandatory=$false)]
    [switch]$Force
)

# Color output functions
function Write-ColoredOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

function Write-Success {
    param([string]$Message)
    Write-ColoredOutput "[$([char]8730)] $Message" "Green"
}

function Write-Error {
    param([string]$Message)
    Write-ColoredOutput "[!] $Message" "Red"
}

function Write-Info {
    param([string]$Message)
    Write-ColoredOutput "[*] $Message" "Cyan"
}

function Write-Warning {
    param([string]$Message)
    Write-ColoredOutput "[!] $Message" "Yellow"
}

# Display banner
function Show-Banner {
    Clear-Host
    Write-ColoredOutput @"
                ____               
    _________  /  _/___  ___  _____
   / ___/ __ \ / // __ \/ _ \/ ___/
  (__  ) / / // // /_/ /  __/ /    
 /____/_/ /_/___/ .___/\___/_/     
               /_/                 

"@ "Red"
    
    Write-ColoredOutput " + -- --=[ https://sn1persecurity.com" "Yellow"
    Write-ColoredOutput " + -- --=[ Sn1per CE Windows Installer" "Yellow"
    Write-Host ""
}

# Check if running as administrator
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Check system requirements
function Test-SystemRequirements {
    Write-Info "Checking system requirements..."
    
    # Check Windows version
    $osVersion = [System.Environment]::OSVersion.Version
    if ($osVersion.Major -lt 10) {
        Write-Error "Windows 10 or higher is required"
        return $false
    }
    
    # Check PowerShell version
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        Write-Error "PowerShell 5.0 or higher is required"
        return $false
    }
    
    # Check available disk space (require at least 2GB)
    $drive = (Get-Location).Drive
    $freeSpace = (Get-WmiObject -Class Win32_LogicalDisk -Filter "DeviceID='$($drive.Name)'").FreeSpace
    if ($freeSpace -lt 2GB) {
        Write-Error "At least 2GB of free disk space is required"
        return $false
    }
    
    Write-Success "System requirements met"
    return $true
}

# Install Chocolatey package manager
function Install-Chocolatey {
    if (!(Get-Command choco -ErrorAction SilentlyContinue)) {
        Write-Info "Installing Chocolatey package manager..."
        try {
            Set-ExecutionPolicy Bypass -Scope Process -Force
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
            Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://chocolatey.org/install.ps1'))
            Write-Success "Chocolatey installed successfully"
            
            # Refresh environment variables
            $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
        } catch {
            Write-Error "Failed to install Chocolatey: $_"
            return $false
        }
    } else {
        Write-Info "Chocolatey is already installed"
    }
    return $true
}

# Install dependencies using Chocolatey
function Install-Dependencies {
    if ($SkipDependencies) {
        Write-Warning "Skipping dependency installation"
        return $true
    }
    
    Write-Info "Installing required dependencies..."
    
    $packages = @(
        "nmap",
        "docker-desktop",
        "git",
        "python3", 
        "nodejs",
        "googlechrome",
        "firefox",
        "curl",
        "wget",
        "7zip"
    )
    
    foreach ($package in $packages) {
        Write-Info "Installing $package..."
        try {
            & choco install $package -y --no-progress
            Write-Success "$package installed"
        } catch {
            Write-Warning "Failed to install $package`: $_"
        }
    }
    
    # Install Python packages
    Write-Info "Installing Python packages..."
    try {
        & python -m pip install --upgrade pip
        & pip install requests beautifulsoup4 python-whois dnspython
        Write-Success "Python packages installed"
    } catch {
        Write-Warning "Failed to install some Python packages: $_"
    }
    
    return $true
}

# Create installation directories
function New-InstallDirectories {
    Write-Info "Creating installation directories..."
    
    $directories = @(
        $InstallPath,
        "$InstallPath\bin",
        "$InstallPath\conf", 
        "$InstallPath\loot",
        "$InstallPath\loot\domains",
        "$InstallPath\loot\screenshots",
        "$InstallPath\loot\nmap", 
        "$InstallPath\loot\reports",
        "$InstallPath\loot\output",
        "$InstallPath\loot\osint",
        "$InstallPath\modes",
        "$InstallPath\templates",
        "$InstallPath\templates\active",
        "$InstallPath\templates\passive",
        "$InstallPath\wordlists",
        "$InstallPath\logs"
    )
    
    foreach ($dir in $directories) {
        if (!(Test-Path $dir)) {
            try {
                New-Item -ItemType Directory -Path $dir -Force | Out-Null
                Write-Success "Created directory: $dir"
            } catch {
                Write-Error "Failed to create directory $dir`: $_"
                return $false
            }
        }
    }
    
    return $true
}

# Copy files to installation directory
function Copy-Files {
    Write-Info "Copying Sn1per files to installation directory..."
    
    $sourceDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
    
    try {
        # Copy main files
        Copy-Item "$sourceDir\sniper.ps1" "$InstallPath\" -Force
        Copy-Item "$sourceDir\sniper-windows.conf" "$InstallPath\sniper.conf" -Force
        Copy-Item "$sourceDir\README.md" "$InstallPath\" -Force -ErrorAction SilentlyContinue
        Copy-Item "$sourceDir\LICENSE.md" "$InstallPath\" -Force -ErrorAction SilentlyContinue
        
        # Copy subdirectories
        $subdirs = @("bin", "conf", "modes", "templates", "wordlists")
        foreach ($subdir in $subdirs) {
            if (Test-Path "$sourceDir\$subdir") {
                Copy-Item "$sourceDir\$subdir\*" "$InstallPath\$subdir\" -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        
        Write-Success "Files copied successfully"
        return $true
    } catch {
        Write-Error "Failed to copy files: $_"
        return $false
    }
}

# Create Windows shortcuts
function New-Shortcuts {
    Write-Info "Creating desktop shortcuts..."
    
    try {
        $WshShell = New-Object -comObject WScript.Shell
        
        # Desktop shortcut
        $desktopPath = [System.Environment]::GetFolderPath('Desktop')
        $shortcut = $WshShell.CreateShortcut("$desktopPath\Sn1per.lnk")
        $shortcut.TargetPath = "powershell.exe"
        $shortcut.Arguments = "-ExecutionPolicy Bypass -File `"$InstallPath\sniper.ps1`""
        $shortcut.WorkingDirectory = $InstallPath
        $shortcut.IconLocation = "powershell.exe,0"
        $shortcut.Description = "Sn1per Community Edition - Windows"
        $shortcut.Save()
        
        # Start Menu shortcut
        $startMenuPath = [System.Environment]::GetFolderPath('CommonStartMenu')
        $programsPath = "$startMenuPath\Programs"
        if (!(Test-Path "$programsPath\Sn1per")) {
            New-Item -ItemType Directory -Path "$programsPath\Sn1per" -Force | Out-Null
        }
        
        $startShortcut = $WshShell.CreateShortcut("$programsPath\Sn1per\Sn1per.lnk")
        $startShortcut.TargetPath = "powershell.exe"
        $startShortcut.Arguments = "-ExecutionPolicy Bypass -File `"$InstallPath\sniper.ps1`""
        $startShortcut.WorkingDirectory = $InstallPath
        $startShortcut.IconLocation = "powershell.exe,0"
        $startShortcut.Description = "Sn1per Community Edition - Windows"
        $startShortcut.Save()
        
        Write-Success "Shortcuts created"
        return $true
    } catch {
        Write-Warning "Failed to create shortcuts: $_"
        return $false
    }
}

# Add to PATH environment variable
function Add-ToPath {
    Write-Info "Adding Sn1per to system PATH..."
    
    try {
        $currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
        if ($currentPath -notlike "*$InstallPath*") {
            $newPath = $currentPath + ";$InstallPath"
            [Environment]::SetEnvironmentVariable("Path", $newPath, "Machine")
            Write-Success "Added to system PATH"
        } else {
            Write-Info "Already in system PATH"
        }
        return $true
    } catch {
        Write-Warning "Failed to add to PATH: $_"
        return $false
    }
}

# Configure Windows Defender exclusions
function Set-DefenderExclusions {
    Write-Info "Configuring Windows Defender exclusions..."
    
    try {
        # Add installation directory to exclusions
        Add-MpPreference -ExclusionPath $InstallPath -ErrorAction SilentlyContinue
        
        # Add common security tool processes to exclusions
        $processes = @("nmap.exe", "docker.exe", "python.exe", "powershell.exe")
        foreach ($process in $processes) {
            Add-MpPreference -ExclusionProcess $process -ErrorAction SilentlyContinue
        }
        
        Write-Success "Windows Defender exclusions configured"
        return $true
    } catch {
        Write-Warning "Failed to configure Windows Defender exclusions: $_"
        return $false
    }
}

# Main installation function
function Start-Installation {
    Show-Banner
    
    if (!$Force) {
        Write-Warning "This script will install Sn1per under $InstallPath"
        $response = Read-Host "Do you want to continue? (y/N)"
        if ($response -notmatch '^[Yy]') {
            Write-Info "Installation cancelled"
            exit 0
        }
    }
    
    # Check if running as administrator
    if (!(Test-Administrator)) {
        Write-Error "This script must be run as Administrator"
        Write-Info "Please right-click on PowerShell and select 'Run as Administrator'"
        exit 1
    }
    
    # Check system requirements
    if (!(Test-SystemRequirements)) {
        Write-Error "System requirements not met"
        exit 1
    }
    
    # Install Chocolatey
    if (!(Install-Chocolatey)) {
        Write-Error "Failed to install Chocolatey"
        exit 1
    }
    
    # Install dependencies
    if (!(Install-Dependencies)) {
        Write-Warning "Some dependencies failed to install"
    }
    
    # Create directories
    if (!(New-InstallDirectories)) {
        Write-Error "Failed to create installation directories"
        exit 1
    }
    
    # Copy files
    if (!(Copy-Files)) {
        Write-Error "Failed to copy files"
        exit 1
    }
    
    # Create shortcuts
    New-Shortcuts | Out-Null
    
    # Add to PATH
    Add-ToPath | Out-Null
    
    # Configure Windows Defender
    Set-DefenderExclusions | Out-Null
    
    Write-Host ""
    Write-Success "Sn1per installation completed successfully!"
    Write-Host ""
    Write-Info "Installation path: $InstallPath"
    Write-Info "To run Sn1per, use: .\sniper.ps1 -Help"
    Write-Info "Or use the desktop shortcut"
    Write-Host ""
    Write-Warning "Note: Some tools require Docker Desktop to be running"
    Write-Warning "Make sure to start Docker Desktop before running security scans"
    Write-Host ""
}

# Run the installation
try {
    Start-Installation
} catch {
    Write-Error "Installation failed: $_"
    exit 1
}

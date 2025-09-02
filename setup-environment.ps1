#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Sn1per Windows Environment Setup and Validation Script
.DESCRIPTION
    Validates the Windows environment for Sn1per CE and sets up necessary components
#>

param(
    [Parameter(Mandatory=$false)]
    [switch]$CheckOnly,
    
    [Parameter(Mandatory=$false)]
    [switch]$InstallMissing,
    
    [Parameter(Mandatory=$false)]
    [switch]$Repair
)

# Import necessary modules
Import-Module Microsoft.PowerShell.Management -Force

function Write-Status {
    param(
        [string]$Message,
        [string]$Status = "INFO"
    )
    
    $color = switch ($Status) {
        "SUCCESS" { "Green" }
        "ERROR" { "Red" }
        "WARNING" { "Yellow" }
        "INFO" { "Cyan" }
        default { "White" }
    }
    
    $prefix = switch ($Status) {
        "SUCCESS" { "[+]" }
        "ERROR" { "[!]" }
        "WARNING" { "[!]" }
        "INFO" { "[*]" }
        default { "[-]" }
    }
    
    Write-Host "$prefix $Message" -ForegroundColor $color
}

function Test-WindowsVersion {
    Write-Status "Checking Windows version..." "INFO"
    
    $osVersion = [System.Environment]::OSVersion.Version
    $buildNumber = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion").CurrentBuild
    
    if ($osVersion.Major -ge 10) {
        Write-Status "Windows version: $($osVersion.Major).$($osVersion.Minor) (Build $buildNumber)" "SUCCESS"
        return $true
    } else {
        Write-Status "Windows 10 or higher required. Current: $($osVersion.Major).$($osVersion.Minor)" "ERROR"
        return $false
    }
}

function Test-PowerShellVersion {
    Write-Status "Checking PowerShell version..." "INFO"
    
    $psVersion = $PSVersionTable.PSVersion
    if ($psVersion.Major -ge 5) {
        Write-Status "PowerShell version: $($psVersion.Major).$($psVersion.Minor)" "SUCCESS"
        return $true
    } else {
        Write-Status "PowerShell 5.0+ required. Current: $($psVersion.Major).$($psVersion.Minor)" "ERROR"
        return $false
    }
}

function Test-AdminRights {
    Write-Status "Checking administrator privileges..." "INFO"
    
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    $isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    
    if ($isAdmin) {
        Write-Status "Running with administrator privileges" "SUCCESS"
        return $true
    } else {
        Write-Status "Administrator privileges required" "ERROR"
        return $false
    }
}

function Test-ExecutionPolicy {
    Write-Status "Checking PowerShell execution policy..." "INFO"
    
    $currentPolicy = Get-ExecutionPolicy
    $acceptablePolicies = @("RemoteSigned", "Unrestricted", "Bypass")
    
    if ($currentPolicy -in $acceptablePolicies) {
        Write-Status "Execution policy: $currentPolicy" "SUCCESS"
        return $true
    } else {
        Write-Status "Execution policy ($currentPolicy) may prevent script execution" "WARNING"
        
        if ($InstallMissing) {
            try {
                Set-ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
                Write-Status "Execution policy updated to RemoteSigned" "SUCCESS"
                return $true
            } catch {
                Write-Status "Failed to update execution policy: $_" "ERROR"
                return $false
            }
        }
        return $false
    }
}

function Test-Tool {
    param(
        [string]$ToolName,
        [string]$Purpose,
        [string]$InstallCommand = $null
    )
    
    Write-Status "Checking for $ToolName..." "INFO"
    
    $tool = Get-Command $ToolName -ErrorAction SilentlyContinue
    if ($tool) {
        $version = ""
        try {
            switch ($ToolName) {
                "nmap" { $version = (& nmap --version 2>$null | Select-Object -First 1) }
                "docker" { $version = (& docker --version 2>$null) }
                "python" { $version = (& python --version 2>$null) }
                "git" { $version = (& git --version 2>$null) }
                "choco" { $version = (& choco --version 2>$null) }
                "node" { $version = (& node --version 2>$null) }
                default { $version = "Available" }
            }
        } catch {
            $version = "Available"
        }
        
        Write-Status "$ToolName found: $version" "SUCCESS"
        return $true
    } else {
        Write-Status "$ToolName not found ($Purpose)" "WARNING"
        
        if ($InstallMissing -and $InstallCommand) {
            Write-Status "Attempting to install $ToolName..." "INFO"
            try {
                Invoke-Expression $InstallCommand
                Write-Status "$ToolName installed successfully" "SUCCESS"
                return $true
            } catch {
                Write-Status "Failed to install $ToolName`: $_" "ERROR"
                return $false
            }
        }
        return $false
    }
}

function Test-DockerStatus {
    Write-Status "Checking Docker Desktop status..." "INFO"
    
    try {
        $dockerInfo = docker info 2>$null
        if ($dockerInfo) {
            Write-Status "Docker Desktop is running" "SUCCESS"
            return $true
        } else {
            Write-Status "Docker Desktop is not running or not responding" "WARNING"
            return $false
        }
    } catch {
        Write-Status "Docker Desktop is not available" "WARNING"
        return $false
    }
}

function Test-NetworkConnectivity {
    Write-Status "Testing network connectivity..." "INFO"
    
    $testSites = @(
        "8.8.8.8",
        "google.com",
        "github.com"
    )
    
    $successful = 0
    foreach ($site in $testSites) {
        if (Test-Connection -ComputerName $site -Count 1 -Quiet -TimeoutSeconds 3) {
            $successful++
        }
    }
    
    if ($successful -eq $testSites.Count) {
        Write-Status "Network connectivity test passed" "SUCCESS"
        return $true
    } elseif ($successful -gt 0) {
        Write-Status "Partial network connectivity ($successful/$($testSites.Count) sites reachable)" "WARNING"
        return $true
    } else {
        Write-Status "Network connectivity test failed" "ERROR"
        return $false
    }
}

function Test-DiskSpace {
    Write-Status "Checking available disk space..." "INFO"
    
    $drive = (Get-Location).Drive
    $freeSpace = (Get-WmiObject -Class Win32_LogicalDisk -Filter "DeviceID='$($drive.Name)'").FreeSpace
    $freeSpaceGB = [math]::Round($freeSpace / 1GB, 2)
    
    if ($freeSpaceGB -gt 5) {
        Write-Status "Available disk space: $freeSpaceGB GB" "SUCCESS"
        return $true
    } elseif ($freeSpaceGB -gt 2) {
        Write-Status "Available disk space: $freeSpaceGB GB (minimum met)" "WARNING"
        return $true
    } else {
        Write-Status "Insufficient disk space: $freeSpaceGB GB (minimum 2GB required)" "ERROR"
        return $false
    }
}

function Test-WindowsDefender {
    Write-Status "Checking Windows Defender settings..." "INFO"
    
    try {
        $preferences = Get-MpPreference -ErrorAction SilentlyContinue
        if ($preferences) {
            $installDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
            $isExcluded = $preferences.ExclusionPath -contains $installDir
            
            if ($isExcluded) {
                Write-Status "Sn1per directory is excluded from Windows Defender" "SUCCESS"
            } else {
                Write-Status "Sn1per directory not excluded from Windows Defender" "WARNING"
                
                if ($InstallMissing) {
                    try {
                        Add-MpPreference -ExclusionPath $installDir
                        Write-Status "Added Windows Defender exclusion for Sn1per directory" "SUCCESS"
                    } catch {
                        Write-Status "Failed to add Windows Defender exclusion: $_" "WARNING"
                    }
                }
            }
        } else {
            Write-Status "Cannot access Windows Defender settings" "WARNING"
        }
    } catch {
        Write-Status "Error checking Windows Defender: $_" "WARNING"
    }
}

function Install-Chocolatey {
    Write-Status "Installing Chocolatey package manager..." "INFO"
    
    try {
        Set-ExecutionPolicy Bypass -Scope Process -Force
        [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
        Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://chocolatey.org/install.ps1'))
        
        # Refresh environment
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
        
        Write-Status "Chocolatey installed successfully" "SUCCESS"
        return $true
    } catch {
        Write-Status "Failed to install Chocolatey: $_" "ERROR"
        return $false
    }
}

function Show-Summary {
    param([hashtable]$Results)
    
    Write-Host ""
    Write-Status "=== SYSTEM VALIDATION SUMMARY ===" "INFO"
    Write-Host ""
    
    $passed = 0
    $total = $Results.Count
    
    foreach ($test in $Results.GetEnumerator()) {
        $status = if ($test.Value) { "PASS" } else { "FAIL" }
        $color = if ($test.Value) { "Green" } else { "Red" }
        
        Write-Host "  $($test.Key.PadRight(30)) " -NoNewline
        Write-Host "[$status]" -ForegroundColor $color
        
        if ($test.Value) { $passed++ }
    }
    
    Write-Host ""
    Write-Status "Results: $passed/$total tests passed" "INFO"
    
    if ($passed -eq $total) {
        Write-Status "System is ready for Sn1per!" "SUCCESS"
    } elseif ($passed -ge ($total * 0.8)) {
        Write-Status "System is mostly ready. Review warnings above." "WARNING"
    } else {
        Write-Status "System requires attention before running Sn1per." "ERROR"
    }
}

function Start-Validation {
    Write-Host ""
    Write-Host "Sn1per Windows Environment Validation" -ForegroundColor Cyan
    Write-Host "======================================" -ForegroundColor Cyan
    Write-Host ""
    
    $results = @{}
    
    # Core system tests
    $results["Windows Version"] = Test-WindowsVersion
    $results["PowerShell Version"] = Test-PowerShellVersion
    $results["Administrator Rights"] = Test-AdminRights
    $results["Execution Policy"] = Test-ExecutionPolicy
    $results["Disk Space"] = Test-DiskSpace
    $results["Network Connectivity"] = Test-NetworkConnectivity
    
    # Tool availability tests
    $results["Chocolatey"] = Test-Tool "choco" "Package manager" "Install-Chocolatey"
    $results["Nmap"] = Test-Tool "nmap" "Network scanning" "choco install nmap -y"
    $results["Docker"] = Test-Tool "docker" "Container tools" "choco install docker-desktop -y"
    $results["Python"] = Test-Tool "python" "Script execution" "choco install python3 -y"
    $results["Git"] = Test-Tool "git" "Version control" "choco install git -y"
    $results["Node.js"] = Test-Tool "node" "JavaScript tools" "choco install nodejs -y"
    
    # Service status tests
    $results["Docker Status"] = Test-DockerStatus
    
    # Security settings
    Test-WindowsDefender
    
    Show-Summary $results
    
    return $results
}

# Main execution
try {
    if ($CheckOnly) {
        Start-Validation | Out-Null
    } elseif ($Repair) {
        Write-Status "Running repair mode..." "INFO"
        $InstallMissing = $true
        Start-Validation | Out-Null
    } else {
        Start-Validation | Out-Null
    }
} catch {
    Write-Status "Validation failed: $_" "ERROR"
    exit 1
}

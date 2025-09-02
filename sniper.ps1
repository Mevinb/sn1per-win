<#
.SYNOPSIS
    Sn1per Community Edition - Windows Version
.DESCRIPTION
    Automated penetration testing framework for Windows
    Original Linux version by @xer0dayz - https://sn1persecurity.com
    Windows port
.PARAMETER Target
    Target domain, IP address, or CIDR range
.PARAMETER Mode
    Scan mode (normal, stealth, discover, web, etc.)
.PARAMETER ConfigFile
    Custom configuration file path
.PARAMETER Workspace
    Workspace alias for organizing results
.PARAMETER Port
    Specific port to scan
.PARAMETER TargetFile
    File containing list of targets
.PARAMETER Osint
    Enable OSINT collection
.PARAMETER Recon
    Enable reconnaissance
.PARAMETER Bruteforce
    Enable bruteforce attacks
.PARAMETER FullPortScan
    Enable full port scanning
#>

param(
    [Parameter(Mandatory=$false)]
    [Alias("t")]
    [string]$Target,
    
    [Parameter(Mandatory=$false)]
    [Alias("m")]
    [ValidateSet("normal", "stealth", "flyover", "discover", "web", "webporthttp", "webporthttps", "webscan", "port", "airstrike", "nuke", "massportscan", "massweb", "masswebscan", "massvulnscan", "vulnscan", "bruteforce", "osint", "recon", "fullportscan", "fullportonly")]
    [string]$Mode = "normal",
    
    [Parameter(Mandatory=$false)]
    [Alias("c")]
    [string]$ConfigFile,
    
    [Parameter(Mandatory=$false)]
    [Alias("w")]
    [string]$Workspace,
    
    [Parameter(Mandatory=$false)]
    [Alias("p")]
    [int]$Port,
    
    [Parameter(Mandatory=$false)]
    [Alias("f")]
    [string]$TargetFile,
    
    [Parameter(Mandatory=$false)]
    [Alias("o")]
    [switch]$Osint,
    
    [Parameter(Mandatory=$false)]
    [Alias("re")]
    [switch]$Recon,
    
    [Parameter(Mandatory=$false)]
    [Alias("b")]
    [switch]$Bruteforce,
    
    [Parameter(Mandatory=$false)]
    [Alias("fp")]
    [switch]$FullPortScan,
    
    [Parameter(Mandatory=$false)]
    [Alias("ws")]
    [switch]$ListWorkspaces,
    
    [Parameter(Mandatory=$false)]
    [Alias("d")]
    [switch]$DeleteWorkspace,
    
    [Parameter(Mandatory=$false)]
    [Alias("dh")]
    [switch]$DeleteHost,
    
    [Parameter(Mandatory=$false)]
    [Alias("dt")]
    [switch]$DeleteTasks,
    
    [Parameter(Mandatory=$false)]
    [Alias("nr")]
    [switch]$NoReport,
    
    [Parameter(Mandatory=$false)]
    [Alias("nl")]
    [switch]$NoLoot,
    
    [Parameter(Mandatory=$false)]
    [Alias("h")]
    [switch]$Help
)

# Global Variables
$VER = "9.2-Windows"
$SCRIPT_DIR = Split-Path -Parent $MyInvocation.MyCommand.Definition
$INSTALL_DIR = $SCRIPT_DIR
$LOOT_DIR = Join-Path $INSTALL_DIR "loot"

# Import Sn1per Windows modules if available
$modulePath = Join-Path $INSTALL_DIR "modules\SniperWindows.psm1"
if (Test-Path $modulePath) {
    try {
        Import-Module $modulePath -Force
        Write-Host "[*] Loaded Sn1per Windows modules" -ForegroundColor Green
    } catch {
        Write-Host "[!] Failed to load Sn1per modules: $_" -ForegroundColor Yellow
    }
}

# Color definitions for console output
$OKBLUE = "Cyan"
$OKRED = "Red" 
$OKGREEN = "Green"
$OKORANGE = "Yellow"
$RESET = "White"

# Create necessary directories
function Initialize-Directories {
    $directories = @(
        $LOOT_DIR,
        (Join-Path $LOOT_DIR "domains"),
        (Join-Path $LOOT_DIR "screenshots"), 
        (Join-Path $LOOT_DIR "nmap"),
        (Join-Path $LOOT_DIR "reports"),
        (Join-Path $LOOT_DIR "output"),
        (Join-Path $LOOT_DIR "osint")
    )
    
    foreach ($dir in $directories) {
        if (!(Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }
}

# Load configuration
function Load-Configuration {
    $configPath = if ($ConfigFile) { $ConfigFile } else { Join-Path $INSTALL_DIR "sniper.conf" }
    
    if (Test-Path $configPath) {
        Write-Host "[*] Loading configuration from $configPath " -ForegroundColor $OKBLUE -NoNewline
        Write-Host "[" -ForegroundColor $OKBLUE -NoNewline
        Write-Host "OK" -ForegroundColor $OKGREEN -NoNewline
        Write-Host "]" -ForegroundColor $OKBLUE
        
        # Parse configuration file
        $config = @{}
        Get-Content $configPath | ForEach-Object {
            if ($_ -match '^([^#][^=]*?)=(.*)$') {
                $key = $matches[1].Trim().Trim('"')
                $value = $matches[2].Trim().Trim('"')
                $config[$key] = $value
            }
        }
        return $config
    } else {
        Write-Host "[!] Configuration file not found: $configPath" -ForegroundColor $OKRED
        return @{}
    }
}

# Check administrator privileges
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Display logo
function Show-Logo {
    Write-Host ""
    Write-Host "                ____               " -ForegroundColor $OKRED
    Write-Host "    _________  /  _/___  ___  _____" -ForegroundColor $OKRED
    Write-Host "   / ___/ __ \ / // __ \/ _ \/ ___/" -ForegroundColor $OKRED
    Write-Host "  (__  ) / / // // /_/ /  __/ /    " -ForegroundColor $OKRED
    Write-Host " /____/_/ /_/___/ .___/\___/_/     " -ForegroundColor $OKRED
    Write-Host "               /_/                 " -ForegroundColor $OKRED
    Write-Host ""
    Write-Host " + -- --=[ https://sn1persecurity.com" -ForegroundColor $OKORANGE
    Write-Host " + -- --=[ Sn1per CE Windows v$VER by @xer0dayz" -ForegroundColor $OKORANGE
    Write-Host ""
}

# Display help
function Show-Help {
    Show-Logo
    
    Write-Host "NORMAL MODE - Basic scan with active and passive checks" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET>"
    Write-Host ""
    
    Write-Host "STEALTH MODE - Non-intrusive scans to avoid WAF/IPS detection" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode stealth"
    Write-Host ""
    
    Write-Host "FLYOVER MODE - Fast multi-threaded high-level scan" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode flyover"
    Write-Host ""
    
    Write-Host "AIRSTRIKE MODE - Quick port/service enumeration" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -TargetFile targets.txt -Mode airstrike"
    Write-Host ""
    
    Write-Host "NUKE MODE - Full comprehensive audit (WARNING: Intensive!)" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -TargetFile targets.txt -Mode nuke -Workspace <WORKSPACE_ALIAS>"
    Write-Host ""
    
    Write-Host "DISCOVER MODE - Network discovery and enumeration" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <CIDR> -Mode discover -Workspace <WORKSPACE_ALIAS>"
    Write-Host ""
    
    Write-Host "PORT MODE - Scan specific port for vulnerabilities" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode port -Port <portnum>"
    Write-Host ""
    
    Write-Host "FULLPORTONLY MODE - Full port scan (1-65535) save to XML" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode fullportonly"
    Write-Host ""
    
    Write-Host "FULLPORTSCAN MODE - Full detailed port scan with service detection" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode fullportscan"
    Write-Host ""
    
    Write-Host "WEB MODE - Full web application scan (ports 80 & 443)" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode web"
    Write-Host ""
    
    Write-Host "WEBPORTHTTP MODE - HTTP web scan on specific port" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode webporthttp -Port <port>"
    Write-Host ""
    
    Write-Host "WEBPORTHTTPS MODE - HTTPS web scan on specific port" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode webporthttps -Port <port>"
    Write-Host ""
    
    Write-Host "WEBSCAN MODE - Full HTTP & HTTPS web application scan" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode webscan"
    Write-Host ""
    
    Write-Host "VULNSCAN MODE - Vulnerability scanning with multiple tools" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode vulnscan"
    Write-Host ""
    
    Write-Host "NUKE MODE WITH TARGET LIST" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -TargetFile targets.txt -Mode nuke -Workspace <WORKSPACE_ALIAS>"
    Write-Host ""
    
    Write-Host "MASS PORT SCAN MODE" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -TargetFile targets.txt -Mode massportscan -Workspace <WORKSPACE_ALIAS>"
    Write-Host ""
    
    Write-Host "MASS WEB SCAN MODE" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -TargetFile targets.txt -Mode massweb -Workspace <WORKSPACE_ALIAS>"
    Write-Host ""
    
    Write-Host "MASS WEBSCAN MODE" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -TargetFile targets.txt -Mode masswebscan -Workspace <WORKSPACE_ALIAS>"
    Write-Host ""
    
    Write-Host "MASS VULNERABILITY SCAN MODE" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -TargetFile targets.txt -Mode massvulnscan -Workspace <WORKSPACE_ALIAS>"
    Write-Host ""
    
    Write-Host "VULNERABILITY SCAN MODE" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode vulnscan"
    Write-Host ""
    
    Write-Host "FULL PORT SCAN MODE" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode fullportscan"
    Write-Host ""
    
    Write-Host "FULL PORT ONLY MODE" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Target <TARGET> -Mode fullportonly"
    Write-Host ""
    
    Write-Host "LIST WORKSPACES" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -ListWorkspaces"
    Write-Host ""
    
    Write-Host "DELETE WORKSPACE" -ForegroundColor $OKBLUE
    Write-Host " .\sniper.ps1 -Workspace <WORKSPACE_ALIAS> -DeleteWorkspace"
    Write-Host ""
}

# Check if Docker is available
function Test-DockerAvailable {
    try {
        $dockerVersion = docker --version 2>$null
        if ($dockerVersion) {
            return $true
        }
    } catch {
        return $false
    }
    return $false
}

# Run Docker-based tools
function Invoke-DockerTool {
    param(
        [string]$Image,
        [string]$Command,
        [string]$Target,
        [string]$OutputFile
    )
    
    if (!(Test-DockerAvailable)) {
        Write-Host "[!] Docker is not available. Please install Docker Desktop for Windows." -ForegroundColor $OKRED
        return $false
    }
    
    $dockerCmd = "docker run --rm -v `"${LOOT_DIR}:/output`" $Image $Command"
    Write-Host "[*] Running: $dockerCmd" -ForegroundColor $OKBLUE
    
    try {
        Invoke-Expression $dockerCmd
        return $true
    } catch {
        Write-Host "[!] Error running Docker command: $_" -ForegroundColor $OKRED
        return $false
    }
}

# Windows-native Nmap scan
function Invoke-NmapScan {
    param(
        [string]$Target,
        [string]$Options = "-sS -sV -O",
        [string]$OutputFile
    )
    
    # Check if nmap is available
    $nmapPath = (Get-Command nmap -ErrorAction SilentlyContinue).Source
    if (!$nmapPath) {
        Write-Host "[!] Nmap not found. Please install Nmap for Windows." -ForegroundColor $OKRED
        return $false
    }
    
    $outputPath = Join-Path $LOOT_DIR "nmap" $OutputFile
    $nmapCmd = "nmap $Options -oA `"$outputPath`" $Target"
    
    Write-Host "[*] Running Nmap scan: $nmapCmd" -ForegroundColor $OKBLUE
    
    try {
        Invoke-Expression $nmapCmd
        return $true
    } catch {
        Write-Host "[!] Error running Nmap: $_" -ForegroundColor $OKRED
        return $false
    }
}

# PowerShell-based port scanner (fallback)
function Invoke-PowerShellPortScan {
    param(
        [string]$Target,
        [int[]]$Ports = @(21,22,23,25,53,80,110,139,443,445,993,995,1723,3306,3389,5432,5900,8080,8443)
    )
    
    Write-Host "[*] Running PowerShell port scan on $Target" -ForegroundColor $OKBLUE
    
    $openPorts = @()
    
    foreach ($port in $Ports) {
        try {
            $tcpClient = New-Object System.Net.Sockets.TcpClient
            $connect = $tcpClient.BeginConnect($Target, $port, $null, $null)
            $wait = $connect.AsyncWaitHandle.WaitOne(1000, $false)
            
            if ($wait) {
                try {
                    $tcpClient.EndConnect($connect)
                    $openPorts += $port
                    Write-Host "[+] Port $port is open" -ForegroundColor $OKGREEN
                } catch {
                    # Port is closed
                }
            }
            $tcpClient.Close()
        } catch {
            # Port is closed or unreachable
        }
    }
    
    return $openPorts
}

# Web technology detection using PowerShell
function Get-WebTechnology {
    param(
        [string]$Url
    )
    
    try {
        $response = Invoke-WebRequest -Uri $Url -Method HEAD -TimeoutSec 10 -ErrorAction Stop
        
        $headers = @{}
        foreach ($header in $response.Headers.GetEnumerator()) {
            $headers[$header.Key] = $header.Value -join ','
        }
        
        Write-Host "[*] Web server headers for ${Url}:" -ForegroundColor $OKBLUE
        $headers.GetEnumerator() | Sort-Object Key | ForEach-Object {
            Write-Host "  $($_.Key): $($_.Value)" -ForegroundColor $RESET
        }
        
        return $headers
    } catch {
        Write-Host "[!] Could not retrieve headers from $Url`: $_" -ForegroundColor $OKRED
        return @{}
    }
}

# Advanced Docker-based vulnerability scanning
function Invoke-VulnerabilityScan {
    param(
        [string]$Target,
        [string]$OutputDir
    )
    
    Write-Host "[*] Starting vulnerability scan with Nuclei..." -ForegroundColor $OKBLUE
    
    if (Test-DockerAvailable) {
        # Run Nuclei vulnerability scanner
        $nucleiCmd = "docker run --rm -v `"${OutputDir}:/output`" projectdiscovery/nuclei -target $Target -o /output/nuclei-results.txt"
        Write-Host "[*] Running: $nucleiCmd" -ForegroundColor $OKBLUE
        try {
            Invoke-Expression $nucleiCmd
            Write-Host "[+] Nuclei scan completed" -ForegroundColor $OKGREEN
        } catch {
            Write-Host "[!] Nuclei scan failed: $_" -ForegroundColor $OKRED
        }
        
        # Run additional vulnerability checks
        $niktoCmd = "docker run --rm -v `"${OutputDir}:/output`" secfigo/nikto -host $Target -Format txt -output /output/nikto-results.txt"
        try {
            Invoke-Expression $niktoCmd
            Write-Host "[+] Nikto scan completed" -ForegroundColor $OKGREEN
        } catch {
            Write-Host "[!] Nikto scan failed: $_" -ForegroundColor $OKRED
        }
    } else {
        Write-Host "[!] Docker not available for vulnerability scanning" -ForegroundColor $OKRED
        # Fallback to basic vulnerability checks
        Invoke-BasicVulnCheck -Target $Target -OutputDir $OutputDir
    }
}

# Web application scanning
function Invoke-WebApplicationScan {
    param(
        [string]$Target,
        [string]$OutputDir,
        [string]$ScanType = "full"
    )
    
    Write-Host "[*] Starting web application scan..." -ForegroundColor $OKBLUE
    
    # Web technology detection
    Get-WebTechnology -Url $Target
    
    if (Test-DockerAvailable) {
        # Directory enumeration with Gobuster
        $gobusterCmd = "docker run --rm -v `"${OutputDir}:/output`" -v `"$INSTALL_DIR/wordlists:/wordlists`" oj9/gobuster dir -u $Target -w /wordlists/web-brute-common.txt -o /output/gobuster-results.txt"
        try {
            Invoke-Expression $gobusterCmd
            Write-Host "[+] Directory enumeration completed" -ForegroundColor $OKGREEN
        } catch {
            Write-Host "[!] Directory enumeration failed: $_" -ForegroundColor $OKRED
        }
        
        # WAF detection
        $wafCmd = "docker run --rm -v `"${OutputDir}:/output`" secfigo/wafw00f $Target"
        try {
            Invoke-Expression $wafCmd
            Write-Host "[+] WAF detection completed" -ForegroundColor $OKGREEN
        } catch {
            Write-Host "[!] WAF detection failed: $_" -ForegroundColor $OKRED
        }
        
        # Web vulnerability scanning with Nikto
        if ($ScanType -eq "full") {
            $niktoCmd = "docker run --rm -v `"${OutputDir}:/output`" secfigo/nikto -host $Target -Format txt -output /output/nikto-web-results.txt"
            try {
                Invoke-Expression $niktoCmd
                Write-Host "[+] Web vulnerability scan completed" -ForegroundColor $OKGREEN
            } catch {
                Write-Host "[!] Web vulnerability scan failed: $_" -ForegroundColor $OKRED
            }
        }
    } else {
        # Fallback web scanning
        Write-Host "[!] Docker not available, using basic web scanning" -ForegroundColor $OKRED
        Invoke-BasicWebScan -Target $Target -OutputDir $OutputDir
    }
}

# Multi-threaded fast scanning for flyover mode
function Invoke-FlyoverScan {
    param(
        [string[]]$Targets,
        [string]$OutputDir
    )
    
    Write-Host "[*] Starting flyover scan on $($Targets.Count) targets..." -ForegroundColor $OKBLUE
    
    $jobs = @()
    foreach ($target in $Targets) {
        $jobs += Start-Job -ScriptBlock {
            param($target, $outputDir)
            
            # Fast port scan
            $commonPorts = @(21,22,23,25,53,80,110,139,443,445,993,995,1433,3306,3389,5432,5900,8080,8443)
            $openPorts = @()
            
            foreach ($port in $commonPorts) {
                try {
                    $tcpClient = New-Object System.Net.Sockets.TcpClient
                    $connect = $tcpClient.BeginConnect($target, $port, $null, $null)
                    $wait = $connect.AsyncWaitHandle.WaitOne(500, $false)
                    
                    if ($wait) {
                        try {
                            $tcpClient.EndConnect($connect)
                            $openPorts += $port
                        } catch {}
                    }
                    $tcpClient.Close()
                } catch {}
            }
            
            # Basic service detection
            $result = @{
                Target = $target
                OpenPorts = $openPorts
                Services = @()
            }
            
            # Try to identify services on open ports
            foreach ($port in $openPorts) {
                $service = switch ($port) {
                    21 { "FTP" }
                    22 { "SSH" }
                    23 { "Telnet" }
                    25 { "SMTP" }
                    53 { "DNS" }
                    80 { "HTTP" }
                    110 { "POP3" }
                    139 { "NetBIOS" }
                    443 { "HTTPS" }
                    445 { "SMB" }
                    993 { "IMAPS" }
                    995 { "POP3S" }
                    1433 { "MSSQL" }
                    3306 { "MySQL" }
                    3389 { "RDP" }
                    5432 { "PostgreSQL" }
                    5900 { "VNC" }
                    8080 { "HTTP-Alt" }
                    8443 { "HTTPS-Alt" }
                    default { "Unknown" }
                }
                $result.Services += "$port/$service"
            }
            
            return $result
        } -ArgumentList $target, $OutputDir
    }
    
    # Wait for all jobs and collect results
    $results = $jobs | Wait-Job | Receive-Job
    $jobs | Remove-Job
    
    # Process and display results
    $totalHosts = $results.Count
    $hostsWithOpenPorts = ($results | Where-Object { $_.OpenPorts.Count -gt 0 }).Count
    
    Write-Host "[+] Flyover scan completed!" -ForegroundColor $OKGREEN
    Write-Host "[*] Total hosts scanned: $totalHosts" -ForegroundColor $OKBLUE
    Write-Host "[*] Hosts with open ports: $hostsWithOpenPorts" -ForegroundColor $OKBLUE
    
    # Save results
    $resultFile = Join-Path $OutputDir "flyover-results.txt"
    $results | ForEach-Object {
        if ($_.OpenPorts.Count -gt 0) {
            Add-Content -Path $resultFile -Value "Host: $($_.Target)"
            Add-Content -Path $resultFile -Value "Open Ports: $($_.OpenPorts -join ', ')"
            Add-Content -Path $resultFile -Value "Services: $($_.Services -join ', ')"
            Add-Content -Path $resultFile -Value "---"
        }
    }
    
    return $results
}

# Full port scanning (all 65535 ports)
function Invoke-FullPortScan {
    param(
        [string]$Target,
        [string]$OutputDir,
        [switch]$OnlyPortScan
    )
    
    Write-Host "[*] Starting full port scan (1-65535) on $Target..." -ForegroundColor $OKBLUE
    Write-Host "[!] This may take a very long time..." -ForegroundColor $OKORANGE
    
    if (Get-Command nmap -ErrorAction SilentlyContinue) {
        $outputFile = Join-Path $OutputDir "nmap-fullport-$Target"
        $nmapCmd = if ($OnlyPortScan) {
            "nmap -p- --min-rate 1000 -oA `"$outputFile`" $Target"
        } else {
            "nmap -p- -sV -sC --min-rate 1000 -oA `"$outputFile`" $Target"
        }
        
        Write-Host "[*] Running: $nmapCmd" -ForegroundColor $OKBLUE
        try {
            Invoke-Expression $nmapCmd
            Write-Host "[+] Full port scan completed" -ForegroundColor $OKGREEN
        } catch {
            Write-Host "[!] Full port scan failed: $_" -ForegroundColor $OKRED
            return $false
        }
    } else {
        Write-Host "[!] Nmap not available, using PowerShell (this will be very slow)" -ForegroundColor $OKRED
        $openPorts = @()
        
        # Scan in chunks to show progress
        for ($startPort = 1; $startPort -le 65535; $startPort += 1000) {
            $endPort = [Math]::Min($startPort + 999, 65535)
            Write-Host "[*] Scanning ports $startPort-$endPort..." -ForegroundColor $OKBLUE
            
            for ($port = $startPort; $port -le $endPort; $port++) {
                try {
                    $tcpClient = New-Object System.Net.Sockets.TcpClient
                    $connect = $tcpClient.BeginConnect($Target, $port, $null, $null)
                    $wait = $connect.AsyncWaitHandle.WaitOne(100, $false)
                    
                    if ($wait) {
                        try {
                            $tcpClient.EndConnect($connect)
                            $openPorts += $port
                            Write-Host "[+] Port $port is open" -ForegroundColor $OKGREEN
                        } catch {}
                    }
                    $tcpClient.Close()
                } catch {}
            }
        }
        
        # Save results
        $resultFile = Join-Path $OutputDir "fullport-powershell-results.txt"
        $openPorts | Out-File -FilePath $resultFile
        Write-Host "[*] Found $($openPorts.Count) open ports" -ForegroundColor $OKGREEN
    }
    
    return $true
}

# Stealth scanning with evasion techniques
function Invoke-StealthScan {
    param(
        [string]$Target,
        [string]$OutputDir
    )
    
    Write-Host "[*] Starting stealth scan on $Target..." -ForegroundColor $OKBLUE
    Write-Host "[*] Using low-profile scanning techniques..." -ForegroundColor $OKORANGE
    
    if (Get-Command nmap -ErrorAction SilentlyContinue) {
        $outputFile = Join-Path $OutputDir "nmap-stealth-$Target"
        # Use SYN scan with fragmentation and slow timing
        $nmapCmd = "nmap -sS -f -T1 --randomize-hosts --data-length 25 -oA `"$outputFile`" $Target"
        
        Write-Host "[*] Running: $nmapCmd" -ForegroundColor $OKBLUE
        try {
            Invoke-Expression $nmapCmd
            Write-Host "[+] Stealth scan completed" -ForegroundColor $OKGREEN
        } catch {
            Write-Host "[!] Stealth scan failed: $_" -ForegroundColor $OKRED
        }
    } else {
        Write-Host "[*] Using PowerShell stealth scanning..." -ForegroundColor $OKBLUE
        # Slower, randomized scanning
        $commonPorts = @(21,22,23,25,53,80,110,139,443,445,993,995,1433,3306,3389,5432,5900,8080,8443)
        $shuffledPorts = $commonPorts | Sort-Object {Get-Random}
        $openPorts = @()
        
        foreach ($port in $shuffledPorts) {
            # Random delay between scans (1-5 seconds)
            Start-Sleep -Seconds (Get-Random -Minimum 1 -Maximum 5)
            
            try {
                $tcpClient = New-Object System.Net.Sockets.TcpClient
                $connect = $tcpClient.BeginConnect($Target, $port, $null, $null)
                $wait = $connect.AsyncWaitHandle.WaitOne(2000, $false)
                
                if ($wait) {
                    try {
                        $tcpClient.EndConnect($connect)
                        $openPorts += $port
                        Write-Host "[+] Port $port is open" -ForegroundColor $OKGREEN
                    } catch {}
                }
                $tcpClient.Close()
            } catch {}
        }
        
        $resultFile = Join-Path $OutputDir "stealth-powershell-results.txt"
        $openPorts | Out-File -FilePath $resultFile
    }
}

# Basic vulnerability checking (fallback when Docker unavailable)
function Invoke-BasicVulnCheck {
    param(
        [string]$Target,
        [string]$OutputDir
    )
    
    Write-Host "[*] Running basic vulnerability checks..." -ForegroundColor $OKBLUE
    
    $vulnResults = @()
    
    # Check for common vulnerable services
    $commonVulnPorts = @{
        21 = "FTP - Check for anonymous login"
        23 = "Telnet - Unencrypted protocol"
        25 = "SMTP - Check for open relay"
        53 = "DNS - Check for zone transfer"
        80 = "HTTP - Check for common vulnerabilities"
        135 = "RPC - Windows RPC endpoint"
        139 = "NetBIOS - SMB over NetBIOS"
        443 = "HTTPS - Check SSL/TLS configuration"
        445 = "SMB - Check for SMB vulnerabilities"
        1433 = "MSSQL - Database service"
        3306 = "MySQL - Database service"
        3389 = "RDP - Remote Desktop Protocol"
        5432 = "PostgreSQL - Database service"
        5900 = "VNC - Remote desktop service"
    }
    
    foreach ($port in $commonVulnPorts.Keys) {
        try {
            $tcpClient = New-Object System.Net.Sockets.TcpClient
            $connect = $tcpClient.BeginConnect($Target, $port, $null, $null)
            $wait = $connect.AsyncWaitHandle.WaitOne(1000, $false)
            
            if ($wait) {
                try {
                    $tcpClient.EndConnect($connect)
                    $vulnResults += "OPEN: Port $port - $($commonVulnPorts[$port])"
                    Write-Host "[!] Potential issue: Port $port is open - $($commonVulnPorts[$port])" -ForegroundColor $OKORANGE
                } catch {}
            }
            $tcpClient.Close()
        } catch {}
    }
    
    # Save vulnerability check results
    $vulnFile = Join-Path $OutputDir "basic-vuln-check.txt"
    $vulnResults | Out-File -FilePath $vulnFile
    
    Write-Host "[+] Basic vulnerability check completed" -ForegroundColor $OKGREEN
}

# Basic web scanning (fallback when Docker unavailable)
function Invoke-BasicWebScan {
    param(
        [string]$Target,
        [string]$OutputDir
    )
    
    Write-Host "[*] Running basic web application scan..." -ForegroundColor $OKBLUE
    
    $webResults = @()
    
    # Common web directories to check
    $webDirs = @("admin", "login", "test", "backup", "config", "wp-admin", "administrator", "phpmyadmin", "manager", "webmail")
    
    foreach ($dir in $webDirs) {
        try {
            $testUrl = "$Target/$dir"
            $response = Invoke-WebRequest -Uri $testUrl -Method HEAD -TimeoutSec 5 -ErrorAction Stop
            $webResults += "FOUND: $testUrl (Status: $($response.StatusCode))"
            Write-Host "[+] Found directory: $testUrl" -ForegroundColor $OKGREEN
        } catch {
            # Directory doesn't exist or is inaccessible
        }
    }
    
    # Save web scan results
    $webFile = Join-Path $OutputDir "basic-web-scan.txt"
    $webResults | Out-File -FilePath $webFile
    
    Write-Host "[+] Basic web scan completed" -ForegroundColor $OKGREEN
}
    param(
        [string]$Target,
        [string]$Mode,
        [hashtable]$Config
    )
    
    Write-Host "[*] Starting $Mode scan against $Target" -ForegroundColor $OKBLUE
    
    # Create target-specific loot directory
    $sanitizedTarget = $Target -replace '[<>:"/\\|?*]', '_'
    $targetLootDir = Join-Path $LOOT_DIR $sanitizedTarget
    if (!(Test-Path $targetLootDir)) {
        New-Item -ItemType Directory -Path $targetLootDir -Force | Out-Null
    }
    
# Main execution function
function Start-Scan {
    param(
        [string]$Target,
        [string]$Mode,
        [hashtable]$Config
    )
    
    Write-Host "[*] Starting $Mode scan against $Target" -ForegroundColor $OKBLUE
    
    # Create target-specific loot directory
    $sanitizedTarget = $Target -replace '[<>:"/\\|?*]', '_'
    $targetLootDir = Join-Path $LOOT_DIR $sanitizedTarget
    if (!(Test-Path $targetLootDir)) {
        New-Item -ItemType Directory -Path $targetLootDir -Force | Out-Null
    }
    
    # Create scan-specific subdirectories
    $scanDirs = @("nmap", "web", "vulns", "osint", "screenshots")
    foreach ($dir in $scanDirs) {
        $scanDir = Join-Path $targetLootDir $dir
        if (!(Test-Path $scanDir)) {
            New-Item -ItemType Directory -Path $scanDir -Force | Out-Null
        }
    }
    
    switch ($Mode) {
        "normal" {
            # NORMAL: Basic scan with active and passive checks
            Write-Host "[*] Performing normal scan with active and passive checks..." -ForegroundColor $OKBLUE
            
            # Standard Nmap scan
            Invoke-NmapScan -Target $Target -Options "-sS -sV -sC -O" -OutputFile "nmap-normal-$sanitizedTarget"
            
            # Web technology detection if HTTP/HTTPS ports detected
            if ($Target -match "^https?://") {
                Get-WebTechnology -Url $Target
            } else {
                # Test common web ports
                foreach ($url in @("http://$Target", "https://$Target")) {
                    try {
                        $response = Invoke-WebRequest -Uri $url -Method HEAD -TimeoutSec 5 -ErrorAction Stop
                        Get-WebTechnology -Url $url
                        break
                    } catch {
                        # Continue to next URL
                    }
                }
            }
            
            # Basic vulnerability assessment
            Invoke-BasicVulnCheck -Target $Target -OutputDir $targetLootDir
        }
        
        "stealth" {
            # STEALTH: Non-intrusive scans to avoid detection
            Write-Host "[*] Performing stealth scan to avoid WAF/IPS detection..." -ForegroundColor $OKBLUE
            Invoke-StealthScan -Target $Target -OutputDir $targetLootDir
        }
        
        "flyover" {
            # FLYOVER: Fast multi-threaded high-level scan
            Write-Host "[*] Performing fast flyover scan..." -ForegroundColor $OKBLUE
            if ($Target -match "/") {
                # Network range - discover hosts first
                $hosts = Invoke-NetworkDiscovery -Target $Target -OutputPath (Join-Path $targetLootDir "discovered-hosts.txt")
                if ($hosts) {
                    Invoke-FlyoverScan -Targets $hosts -OutputDir $targetLootDir
                }
            } else {
                # Single target
                Invoke-FlyoverScan -Targets @($Target) -OutputDir $targetLootDir
            }
        }
        
        "airstrike" {
            # AIRSTRIKE: Quick enumeration of open ports/services on multiple hosts
            Write-Host "[*] Performing airstrike scan - quick port enumeration..." -ForegroundColor $OKBLUE
            Invoke-FlyoverScan -Targets @($Target) -OutputDir $targetLootDir
            
            # Basic service fingerprinting
            $commonPorts = @(21,22,23,25,53,80,110,139,443,445,993,995,1433,3306,3389,5432,5900,8080,8443)
            Invoke-NmapScan -Target $Target -Options "-p $($commonPorts -join ',') -sV --version-intensity 0" -OutputFile "nmap-airstrike-$sanitizedTarget"
        }
        
        "nuke" {
            # NUKE: Full comprehensive audit
            Write-Host "[*] Performing NUKE scan - comprehensive audit..." -ForegroundColor $OKRED
            Write-Host "[!] WARNING: This is an intensive scan that may take hours!" -ForegroundColor $OKORANGE
            
            # Full port scan
            Invoke-FullPortScan -Target $Target -OutputDir $targetLootDir
            
            # Web application scanning
            foreach ($url in @("http://$Target", "https://$Target")) {
                try {
                    $response = Invoke-WebRequest -Uri $url -Method HEAD -TimeoutSec 5 -ErrorAction Stop
                    Invoke-WebApplicationScan -Target $url -OutputDir $targetLootDir -ScanType "full"
                } catch {
                    # Continue to next URL
                }
            }
            
            # Vulnerability scanning
            Invoke-VulnerabilityScan -Target $Target -OutputDir $targetLootDir
            
            # OSINT collection
            if ($Osint -or $true) {  # Always run OSINT in nuke mode
                Invoke-DnsEnumeration -Domain $Target -OutputPath (Join-Path $targetLootDir "dns-enumeration.txt")
                Get-WhoisInformation -Domain $Target | Out-File -FilePath (Join-Path $targetLootDir "whois-info.txt")
            }
        }
        
        "discover" {
            # DISCOVER: Network discovery and enumeration
            Write-Host "[*] Performing network discovery..." -ForegroundColor $OKBLUE
            $discoveredHosts = Invoke-NetworkDiscovery -Target $Target -OutputPath (Join-Path $targetLootDir "network-discovery.txt")
            
            if ($discoveredHosts) {
                Write-Host "[*] Discovered $($discoveredHosts.Count) hosts, performing basic scans..." -ForegroundColor $OKBLUE
                foreach ($host in $discoveredHosts) {
                    $hostDir = Join-Path $targetLootDir $host
                    if (!(Test-Path $hostDir)) {
                        New-Item -ItemType Directory -Path $hostDir -Force | Out-Null
                    }
                    Invoke-PowerShellPortScan -Target $host
                }
            }
        }
        
        "web" {
            # WEB: Full web application scan (ports 80 & 443)
            Write-Host "[*] Performing web application scan..." -ForegroundColor $OKBLUE
            
            # Scan web ports specifically
            Invoke-NmapScan -Target $Target -Options "-p 80,443,8080,8443 -sV --script http-enum,http-headers,http-methods,http-robots.txt" -OutputFile "nmap-web-$sanitizedTarget"
            
            # Web application scanning
            foreach ($url in @("http://$Target", "https://$Target", "http://$Target:8080", "https://$Target:8443")) {
                try {
                    $response = Invoke-WebRequest -Uri $url -Method HEAD -TimeoutSec 5 -ErrorAction Stop
                    Invoke-WebApplicationScan -Target $url -OutputDir $targetLootDir
                } catch {
                    # Continue to next URL
                }
            }
        }
        
        "webporthttp" {
            # WEBPORTHTTP: HTTP web scan on specific port
            if ($Port) {
                $url = "http://${Target}:${Port}"
                Write-Host "[*] Performing HTTP web scan on port $Port..." -ForegroundColor $OKBLUE
                Invoke-WebApplicationScan -Target $url -OutputDir $targetLootDir
            } else {
                Write-Host "[!] Port number required for webporthttp mode" -ForegroundColor $OKRED
            }
        }
        
        "webporthttps" {
            # WEBPORTHTTPS: HTTPS web scan on specific port
            if ($Port) {
                $url = "https://${Target}:${Port}"
                Write-Host "[*] Performing HTTPS web scan on port $Port..." -ForegroundColor $OKBLUE
                Invoke-WebApplicationScan -Target $url -OutputDir $targetLootDir
            } else {
                Write-Host "[!] Port number required for webporthttps mode" -ForegroundColor $OKRED
            }
        }
        
        "webscan" {
            # WEBSCAN: Full HTTP & HTTPS web application scan
            Write-Host "[*] Performing comprehensive web application scan..." -ForegroundColor $OKBLUE
            
            foreach ($url in @("http://$Target", "https://$Target")) {
                try {
                    $response = Invoke-WebRequest -Uri $url -Method HEAD -TimeoutSec 5 -ErrorAction Stop
                    Write-Host "[*] Scanning $url..." -ForegroundColor $OKBLUE
                    Invoke-WebApplicationScan -Target $url -OutputDir $targetLootDir -ScanType "full"
                } catch {
                    Write-Host "[!] $url not accessible" -ForegroundColor $OKORANGE
                }
            }
        }
        
        "port" {
            # PORT: Scan specific port for vulnerabilities
            if ($Port) {
                Write-Host "[*] Scanning port $Port for vulnerabilities..." -ForegroundColor $OKBLUE
                Invoke-NmapScan -Target $Target -Options "-p $Port -sV -sC --script vuln" -OutputFile "nmap-port-${Port}-$sanitizedTarget"
            } else {
                Write-Host "[!] Port number required for port mode" -ForegroundColor $OKRED
            }
        }
        
        "fullportonly" {
            # FULLPORTONLY: Full port scan only, save to XML
            Write-Host "[*] Performing full port scan (1-65535)..." -ForegroundColor $OKBLUE
            Invoke-FullPortScan -Target $Target -OutputDir $targetLootDir -OnlyPortScan
        }
        
        "fullportscan" {
            # FULLPORTSCAN: Full detailed port scan with service detection
            Write-Host "[*] Performing full detailed port scan..." -ForegroundColor $OKBLUE
            Invoke-FullPortScan -Target $Target -OutputDir $targetLootDir
        }
        
        "vulnscan" {
            # VULNSCAN: Vulnerability scanning
            Write-Host "[*] Performing vulnerability scan..." -ForegroundColor $OKBLUE
            Invoke-VulnerabilityScan -Target $Target -OutputDir $targetLootDir
        }
        
        "massportscan" {
            # MASSPORTSCAN: Full port scan on multiple targets
            Write-Host "[*] Mass port scanning mode requires target file" -ForegroundColor $OKBLUE
            if ($TargetFile) {
                $targets = Get-Content $TargetFile
                foreach ($t in $targets) {
                    if ($t.Trim()) {
                        Write-Host "[*] Full port scanning $($t.Trim())..." -ForegroundColor $OKBLUE
                        Invoke-FullPortScan -Target $t.Trim() -OutputDir $targetLootDir -OnlyPortScan
                    }
                }
            }
        }
        
        "massweb" {
            # MASSWEB: Web scan on multiple targets
            Write-Host "[*] Mass web scanning mode" -ForegroundColor $OKBLUE
            # This should be handled in the target file processing section
        }
        
        "masswebscan" {
            # MASSWEBSCAN: Comprehensive web scan on multiple targets
            Write-Host "[*] Mass web application scanning mode" -ForegroundColor $OKBLUE
            # This should be handled in the target file processing section
        }
        
        "massvulnscan" {
            # MASSVULNSCAN: Vulnerability scan on multiple targets
            Write-Host "[*] Mass vulnerability scanning mode" -ForegroundColor $OKBLUE
            # This should be handled in the target file processing section
        }
        
        default {
            # Fallback to PowerShell port scan
            Write-Host "[*] Using default PowerShell port scanning..." -ForegroundColor $OKBLUE
            $openPorts = Invoke-PowerShellPortScan -Target $Target
            Write-Host "[*] Open ports found: $($openPorts -join ', ')" -ForegroundColor $OKGREEN
        }
    }
    
    # OSINT collection if requested
    if ($Osint) {
        Write-Host "[*] Performing OSINT collection..." -ForegroundColor $OKBLUE
        Invoke-DnsEnumeration -Domain $Target -OutputPath (Join-Path $targetLootDir "dns-enumeration.txt")
        Get-WhoisInformation -Domain $Target | Out-File -FilePath (Join-Path $targetLootDir "whois-info.txt")
    }
    
    # Generate report if not disabled
    if (!$NoReport) {
        $scanResults = @{
            "Target" = $Target
            "Mode" = $Mode
            "Timestamp" = Get-Date
            "OutputDirectory" = $targetLootDir
        }
        
        New-ScanReport -Target $Target -Results $scanResults -OutputPath (Join-Path $targetLootDir "scan-report.html")
    }
    
    Write-Host "[*] Scan completed. Results saved to: $targetLootDir" -ForegroundColor $OKGREEN
}

# Main script execution
try {
    Show-Logo
    
    # Check administrator privileges
    if (!(Test-Administrator)) {
        Write-Host "[!] Warning: Not running as Administrator" -ForegroundColor $OKRED
        Write-Host "[!] Some advanced features may not work properly" -ForegroundColor $OKORANGE
        Write-Host "[!] For full functionality, restart PowerShell as Administrator" -ForegroundColor $OKORANGE
        Write-Host ""
    }
    
    # Show help if requested or no parameters provided
    if ($Help -or (!$Target -and !$TargetFile)) {
        Show-Help
        exit 0
    }
    
    # Initialize directories
    Initialize-Directories
    
    # Load configuration
    $config = Load-Configuration
    
    # Process target file if provided
    if ($TargetFile) {
        if (!(Test-Path $TargetFile)) {
            Write-Host "[!] Target file not found: $TargetFile" -ForegroundColor $OKRED
            exit 1
        }
        
        $targets = Get-Content $TargetFile
        foreach ($t in $targets) {
            if ($t.Trim()) {
                Start-Scan -Target $t.Trim() -Mode $Mode -Config $config
            }
        }
    } elseif ($Target) {
        Start-Scan -Target $Target -Mode $Mode -Config $config
    }
    
    Write-Host "[*] Sn1per scan completed!" -ForegroundColor $OKGREEN
    
} catch {
    Write-Host "[!] An error occurred: $_" -ForegroundColor $OKRED
    exit 1
}

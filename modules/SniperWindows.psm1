# Sn1per Windows PowerShell Modules
# Additional functionality for the Windows port

# Network Discovery Module
function Invoke-NetworkDiscovery {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Target,
        [string]$OutputPath
    )
    
    Write-Host "[*] Starting network discovery for $Target" -ForegroundColor Cyan
    
        # Parse CIDR notation
        if ($Target -match '^(\d+\.\d+\.\d+\.\d+)/(\d+)$') {
            $network = $matches[1]
            $cidr = [int]$matches[2]
            
            Write-Host "[*] Scanning network: $network/$cidr" -ForegroundColor Yellow        # Use nmap for network discovery if available
        if (Get-Command nmap -ErrorAction SilentlyContinue) {
            $nmapCmd = "nmap -sn $Target"
            if ($OutputPath) {
                $nmapCmd += " -oA `"$OutputPath`""
            }
            Invoke-Expression $nmapCmd
        } else {
            Write-Host "[!] Nmap not found, using PowerShell ping sweep" -ForegroundColor Yellow
            Invoke-PingSweep -Target $Target
        }
    } else {
        Write-Host "[!] Invalid CIDR format. Use format: 192.168.1.0/24" -ForegroundColor Red
    }
}

# PowerShell Ping Sweep
function Invoke-PingSweep {
    param(
        [string]$Target
    )
    
    if ($Target -match '^(\d+\.\d+\.\d+)\.\d+/24$') {
        $subnet = $matches[1]
        $liveHosts = @()
        
        Write-Host "[*] Performing ping sweep on $subnet.0/24" -ForegroundColor Cyan
        
        $jobs = 1..254 | ForEach-Object {
            Start-Job -ScriptBlock {
                param($subnet, $octet)
                $ip = "$subnet.$octet"
                if (Test-Connection -ComputerName $ip -Count 1 -Quiet -TimeoutSeconds 2) {
                    return $ip
                }
            } -ArgumentList $subnet, $_
        }
        
        $liveHosts = $jobs | Wait-Job | Receive-Job | Where-Object { $_ }
        $jobs | Remove-Job
        
        foreach ($host in $liveHosts) {
            Write-Host "[+] $host is alive" -ForegroundColor Green
        }
        
        return $liveHosts
    }
}

# Web Screenshot Module
function Get-WebScreenshot {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Url,
        [string]$OutputPath = ".\screenshot.png",
        [int]$Width = 1920,
        [int]$Height = 1080
    )
    
    Write-Host "[*] Taking screenshot of $Url" -ForegroundColor Cyan
    
    # Try Chrome first
    $chromePath = "C:\Program Files\Google\Chrome\Application\chrome.exe"
    if (Test-Path $chromePath) {
        try {
            $chromeArgs = @(
                "--headless",
                "--disable-gpu", 
                "--virtual-time-budget=5000",
                "--window-size=$Width,$Height",
                "--screenshot=`"$OutputPath`"",
                $Url
            )
            
            & $chromePath $chromeArgs
            
            if (Test-Path $OutputPath) {
                Write-Host "[+] Screenshot saved to $OutputPath" -ForegroundColor Green
                return $true
            }
        } catch {
            Write-Host "[!] Chrome screenshot failed: $_" -ForegroundColor Red
        }
    }
    
    # Fallback to PowerShell web request
    try {
        Add-Type -AssemblyName System.Drawing
        Add-Type -AssemblyName System.Windows.Forms
        
        $web = New-Object System.Windows.Forms.WebBrowser
        $web.Size = New-Object System.Drawing.Size($Width, $Height)
        $web.Navigate($Url)
        
        # Wait for page to load
        Start-Sleep -Seconds 5
        
        $bitmap = New-Object System.Drawing.Bitmap($Width, $Height)
        $web.DrawToBitmap($bitmap, (New-Object System.Drawing.Rectangle(0, 0, $Width, $Height)))
        $bitmap.Save($OutputPath, [System.Drawing.Imaging.ImageFormat]::Png)
        
        Write-Host "[+] Screenshot saved to $OutputPath" -ForegroundColor Green
        return $true
    } catch {
        Write-Host "[!] PowerShell screenshot failed: $_" -ForegroundColor Red
        return $false
    }
}

# DNS Enumeration Module
function Invoke-DnsEnumeration {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Domain,
        [string]$OutputPath
    )
    
    Write-Host "[*] Starting DNS enumeration for $Domain" -ForegroundColor Cyan
    
    $results = @()
    
    # Common DNS record types
    $recordTypes = @("A", "AAAA", "CNAME", "MX", "NS", "TXT", "SOA")
    
    foreach ($type in $recordTypes) {
        try {
            $records = Resolve-DnsName -Name $Domain -Type $type -ErrorAction SilentlyContinue
            if ($records) {
                $results += $records
                Write-Host "[+] Found $type records for $Domain" -ForegroundColor Green
            }
        } catch {
            # Silently continue if record type not found
        }
    }
    
    # Common subdomains
    $subdomains = @("www", "mail", "ftp", "admin", "test", "dev", "staging", "api", "blog", "shop")
    
    Write-Host "[*] Testing common subdomains..." -ForegroundColor Cyan
    foreach ($sub in $subdomains) {
        try {
            $subdomain = "$sub.$Domain"
            $result = Resolve-DnsName -Name $subdomain -ErrorAction SilentlyContinue
            if ($result) {
                $results += $result
                Write-Host "[+] Found subdomain: $subdomain" -ForegroundColor Green
            }
        } catch {
            # Silently continue if subdomain not found
        }
    }
    
    # Save results if output path specified
    if ($OutputPath) {
        $results | Out-File -FilePath $OutputPath
        Write-Host "[*] DNS enumeration results saved to $OutputPath" -ForegroundColor Cyan
    }
    
    return $results
}

# WHOIS Lookup Module
function Get-WhoisInformation {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Domain
    )
    
    Write-Host "[*] Performing WHOIS lookup for $Domain" -ForegroundColor Cyan
    
    try {
        # Fallback to web-based WHOIS
        $whoisUrl = "https://www.whois.net/whois/$Domain"
        $response = Invoke-WebRequest -Uri $whoisUrl -TimeoutSec 10 -ErrorAction Stop
        
        # Parse basic information from response
        $content = $response.Content
        if ($content -match "Registrar:\s*(.+)") {
            Write-Host "[+] Registrar: $($matches[1])" -ForegroundColor Green
        }
        if ($content -match "Creation Date:\s*(.+)") {
            Write-Host "[+] Creation Date: $($matches[1])" -ForegroundColor Green
        }
        if ($content -match "Expiration Date:\s*(.+)") {
            Write-Host "[+] Expiration Date: $($matches[1])" -ForegroundColor Green
        }
        
        return $content
    } catch {
        Write-Host "[!] WHOIS lookup failed: $_" -ForegroundColor Red
        return $null
    }
}

# Vulnerability Database Check
function Test-VulnerabilityDatabase {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Software,
        [string]$Version
    )
    
    Write-Host "[*] Checking vulnerability database for $Software $Version" -ForegroundColor Cyan
    
    try {
        # Query CVE database (simplified)
        $searchTerm = "$Software $Version"
        $cveUrl = "https://cve.mitre.org/cgi-bin/cvekey.cgi?keyword=$searchTerm"
        
        Write-Host "[*] Searching CVE database..." -ForegroundColor Yellow
        Write-Host "[*] Manual check recommended: $cveUrl" -ForegroundColor Yellow
        
        # Note: Real implementation would require API access to vulnerability databases
        # This is a placeholder for the concept
        
    } catch {
        Write-Host "[!] Vulnerability database check failed: $_" -ForegroundColor Red
    }
}

# Report Generation Module
function New-ScanReport {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Target,
        [hashtable]$Results,
        [string]$OutputPath = "scan_report.html"
    )
    
    Write-Host "[*] Generating scan report for $Target" -ForegroundColor Cyan
    
    $html = @"
<!DOCTYPE html>
<html>
<head>
    <title>Sn1per Windows Scan Report - $Target</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .header { background-color: #2c3e50; color: white; padding: 20px; text-align: center; }
        .section { margin: 20px 0; padding: 15px; border-left: 4px solid #3498db; }
        .finding { background-color: #f8f9fa; padding: 10px; margin: 10px 0; border-radius: 5px; }
        .critical { border-left-color: #e74c3c; }
        .high { border-left-color: #f39c12; }
        .medium { border-left-color: #f1c40f; }
        .low { border-left-color: #27ae60; }
        .info { border-left-color: #3498db; }
        pre { background-color: #2c3e50; color: white; padding: 10px; border-radius: 5px; overflow-x: auto; }
    </style>
</head>
<body>
    <div class="header">
        <h1>Sn1per Windows Security Scan Report</h1>
        <h2>Target: $Target</h2>
        <p>Generated: $(Get-Date)</p>
    </div>
    
    <div class="section">
        <h2>Executive Summary</h2>
        <p>This report contains the results of an automated security scan performed using Sn1per Windows Edition.</p>
    </div>
    
    <div class="section">
        <h2>Scan Information</h2>
        <div class="finding info">
            <strong>Target:</strong> $Target<br>
            <strong>Scan Date:</strong> $(Get-Date)<br>
            <strong>Tool:</strong> Sn1per Community Edition - Windows Port<br>
            <strong>Scan Type:</strong> Automated Security Assessment
        </div>
    </div>
"@

    # Add results sections
    if ($Results -and $Results.Count -gt 0) {
        $html += @"
    <div class="section">
        <h2>Findings</h2>
"@
        
        foreach ($key in $Results.Keys) {
            $html += @"
        <div class="finding">
            <strong>$($key):</strong><br>
            <pre>$($Results[$key] | Out-String)</pre>
        </div>
"@
        }
        
        $html += "</div>"
    }
    
    $html += @"
    <div class="section">
        <h2>Recommendations</h2>
        <div class="finding">
            <ul>
                <li>Review all identified open ports and services</li>
                <li>Ensure all software is up to date with latest security patches</li>
                <li>Implement proper network segmentation and firewall rules</li>
                <li>Conduct regular security assessments</li>
                <li>Review and update security policies</li>
            </ul>
        </div>
    </div>
    
    <div class="section">
        <h2>Disclaimer</h2>
        <div class="finding">
            <p>This scan was performed using automated tools and may not identify all potential security issues. 
            Manual testing and expert analysis are recommended for comprehensive security assessment.</p>
        </div>
    </div>
</body>
</html>
"@
    
    try {
        $html | Out-File -FilePath $OutputPath -Encoding UTF8
        Write-Host "[+] Report generated: $OutputPath" -ForegroundColor Green
        return $true
    } catch {
        Write-Host "[!] Failed to generate report: $_" -ForegroundColor Red
        return $false
    }
}

# Utility function to check tool availability
function Test-ToolAvailability {
    $tools = @{
        "nmap" = "Network scanning"
        "docker" = "Container-based tools"
        "python" = "Python-based scripts"
        "chrome" = "Web screenshots"
        "curl" = "HTTP requests"
    }
    
    Write-Host "[*] Checking tool availability..." -ForegroundColor Cyan
    
    $available = @{}
    foreach ($tool in $tools.Keys) {
        if (Get-Command $tool -ErrorAction SilentlyContinue) {
            Write-Host "[+] $tool is available ($($tools[$tool]))" -ForegroundColor Green
            $available[$tool] = $true
        } else {
            Write-Host "[!] $tool is not available ($($tools[$tool]))" -ForegroundColor Yellow
            $available[$tool] = $false
        }
    }
    
    return $available
}

# Export all functions
Export-ModuleMember -Function *

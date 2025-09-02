# Sn1per Windows Port

<p align="center">
  <img src="https://raw.githubusercontent.com/1N3/Sn1per/master/sn1per.png" alt="Sn1per Logo" width="400"/>
</p>

<p align="center">
  <strong>Professional Penetration Testing Framework for Windows</strong><br>
  Complete PowerShell port of the popular Linux Sn1per security tool
</p>

<p align="center">
  <img alt="PowerShell" src="https://img.shields.io/badge/PowerShell-5.1+-blue.svg">
  <img alt="Windows" src="https://img.shields.io/badge/Windows-10%2F11-green.svg">
  <img alt="Docker" src="https://img.shields.io/badge/Docker-Optional-blue.svg">
  <img alt="License" src="https://img.shields.io/badge/License-GPL%20v3-red.svg">
  <img alt="GitHub release" src="https://img.shields.io/github/release/Mevinb/sn1per-windows.svg">
  <img alt="GitHub issues" src="https://img.shields.io/github/issues/Mevinb/sn1per-windows.svg">
</p>

---

## 🚀 About This Windows Port

This is a **complete Windows PowerShell port** of the original [Sn1per Community Edition](https://github.com/1N3/Sn1per) by @xer0dayz. It brings all the powerful penetration testing capabilities of Sn1per to Windows environments while maintaining full compatibility with the original scan modes and features.

**🎯 Built for Windows professionals, red teams, and security researchers who need powerful reconnaissance and vulnerability assessment tools on Windows platforms.**

---

## ✨ Key Features

| Feature | Description |
|---------|-------------|
| **🔥 Complete Feature Parity** | All 17+ scan modes from Linux version |
| **🐳 Docker Integration** | Seamless Linux tool compatibility via containers |
| **⚡ PowerShell Native** | High-performance Windows-native scanning |
| **🧵 Multi-threaded** | Concurrent operations for faster results |
| **🕵️ OSINT Collection** | Comprehensive intelligence gathering |
| **🌐 Web App Security** | Advanced web application testing |
| **📊 Professional Reporting** | HTML/XML security reports |
| **🛡️ Enterprise Ready** | Security audited, safe for corporate use |

---

## 🎯 All Scan Modes Available

| Mode | Description | Use Case |
|------|-------------|----------|
| **NORMAL** | Basic active/passive security scan | Standard penetration testing |
| **STEALTH** | Non-intrusive scans (WAF/IPS evasion) | Red team operations |
| **FLYOVER** | Fast multi-threaded high-level scan | Quick reconnaissance |
| **AIRSTRIKE** | Rapid port/service enumeration | Initial discovery |
| **NUKE** | Full comprehensive security audit | Complete assessment |
| **DISCOVER** | Network discovery and enumeration | Internal network mapping |
| **PORT** | Specific port vulnerability scanning | Targeted testing |
| **FULLPORTONLY** | Complete port scan (1-65535) | Full port coverage |
| **MASSPORTSCAN** | Mass port scanning multiple targets | Large-scale assessment |
| **WEB** | Web application security scanning | Web app penetration testing |
| **MASSWEB** | Mass web application scanning | Multiple web targets |
| **WEBPORTHTTP** | HTTP web scan on specific port | Custom port web testing |
| **WEBPORTHTTPS** | HTTPS web scan on specific port | Secure web testing |
| **WEBSCAN** | Full HTTP & HTTPS web app scan | Comprehensive web audit |
| **MASSWEBSCAN** | Mass webscan across multiple targets | Large web infrastructure |
| **VULNSCAN** | Vulnerability scanning and assessment | Security vulnerability testing |
| **MASSVULNSCAN** | Mass vulnerability scanning | Enterprise vulnerability management |

---

## ⚡ Quick Start

### 1. Prerequisites
- **Windows 10/11** with PowerShell 5.1+
- **Administrator privileges** (for installation only)
- **Docker Desktop** (optional, for Linux tool compatibility)

### 2. Installation
```powershell
# Clone the repository
git clone https://github.com/Mevinb/sn1per-windows.git
cd sn1per-windows

# Run the installer (as Administrator)
.\install-windows.ps1

# Or install to custom location
.\install-windows.ps1 -InstallPath "C:\CustomPath\Sn1per"
```

### 3. Basic Usage
```powershell
# Quick flyover scan
.\sniper.ps1 -target example.com -mode flyover

# Stealth web application scan  
.\sniper.ps1 -target webapp.com -mode stealth

# Full comprehensive audit
.\sniper.ps1 -target company.com -mode nuke

# Port-specific scanning
.\sniper.ps1 -target server.com -mode port -port 8080

# Mass scanning from file
.\sniper.ps1 -list targets.txt -mode massportscan
```

---

## 🛠️ Installation Options

### Automated Installation (Recommended)
```powershell
# Full installation with all dependencies
.\install-windows.ps1

# Custom installation path
.\install-windows.ps1 -InstallPath "D:\Security\Sn1per"

# Install without Docker (PowerShell-only mode)
.\install-windows.ps1 -SkipDocker
```

### Manual Installation
```powershell
# 1. Install Chocolatey (if not installed)
Set-ExecutionPolicy Bypass -Scope Process -Force
iex ((New-Object System.Net.WebClient).DownloadString('https://chocolatey.org/install.ps1'))

# 2. Install required tools
choco install nmap docker-desktop curl wget -y

# 3. Setup environment
.\setup-environment.ps1
```

---

## 📋 Advanced Usage Examples

### Web Application Testing
```powershell
# Comprehensive web app scan
.\sniper.ps1 -target https://webapp.example.com -mode webscan

# Multiple web targets
.\sniper.ps1 -list webapps.txt -mode massweb

# Custom port web scanning
.\sniper.ps1 -target internal.company.com -mode webporthttp -port 8080
```

### Network Reconnaissance  
```powershell
# Network discovery
.\sniper.ps1 -target 192.168.1.0/24 -mode discover

# Full port scan with service detection
.\sniper.ps1 -target server.company.com -mode fullportonly

# Stealth reconnaissance
.\sniper.ps1 -target target.com -mode stealth
```

### Vulnerability Assessment
```powershell
# Single target vulnerability scan
.\sniper.ps1 -target server.example.com -mode vulnscan

# Mass vulnerability assessment
.\sniper.ps1 -list servers.txt -mode massvulnscan

# Full security audit
.\sniper.ps1 -target company-network.com -mode nuke
```

---

## 🐳 Docker Integration

The Windows port seamlessly integrates with Docker to provide access to Linux-specific security tools:

```powershell
# Automatic Docker usage (when available)
.\sniper.ps1 -target example.com -mode normal

# Force Docker mode
.\sniper.ps1 -target example.com -mode normal -UseDocker

# PowerShell-only mode (no Docker)
.\sniper.ps1 -target example.com -mode normal -NoDocker
```

### Supported Docker Tools
- **Nmap** - Network discovery and security auditing
- **Masscan** - High-speed port scanner
- **Gobuster** - Directory/file brute-forcer  
- **SQLmap** - SQL injection testing
- **Nikto** - Web server scanner
- **And many more...**

---

## 📊 Output and Reporting

### Report Locations
```
C:\Program Files\Sn1per\loot\
├── domains\          # Domain enumeration results
├── screenshots\      # Web application screenshots  
├── nmap\             # Nmap scan results (XML/HTML)
├── reports\          # Consolidated security reports
├── output\           # Raw tool outputs
└── osint\            # OSINT/intelligence data
```

### Report Formats
- **HTML Reports** - Professional web-viewable reports
- **XML Output** - Machine-readable scan data
- **JSON Data** - API-friendly structured data
- **CSV Exports** - Spreadsheet-compatible results

---

## ⚙️ Configuration

### Main Configuration File
Edit `sniper.conf` to customize:

```ini
# Scan timing and performance
THREADS=10
TIMEOUT=30
DELAY=1

# Tool preferences  
PREFERRED_DNS=8.8.8.8
USE_DOCKER=true
DOCKER_TIMEOUT=300

# Output preferences
GENERATE_REPORTS=true
TAKE_SCREENSHOTS=true
SAVE_RAW_OUTPUT=true

# Web scanning options
USER_AGENT="Mozilla/5.0 (Windows NT 10.0; Win64; x64)"
WEB_PORTS=80,443,8080,8443
```

---

## 🔒 Security Considerations

### ✅ Security Audit Results
- **Code Audited** - Clean PowerShell code, no malicious operations
- **Safe Execution** - No system damage or malicious behavior
- **Sandboxed** - Docker containers provide additional isolation
- **Logging** - All activities logged for audit trails
- **Configurable** - Granular control over scan intensity

### Administrator Privileges
Admin rights are required **only** for:
- Installing Chocolatey packages
- Setting up Windows Defender exclusions  
- Creating directories in Program Files
- Docker container management

**The tool is 100% safe to run with administrator privileges.**

---

## 🚀 Performance Features

### Multi-threading Support
```powershell
# Increase thread count for faster scanning
.\sniper.ps1 -target example.com -mode flyover -threads 20

# Optimize for speed vs stealth
.\sniper.ps1 -target example.com -mode normal -delay 0
```

### PowerShell Native vs Docker
```powershell
# PowerShell-native mode (faster for basic scans)
.\sniper.ps1 -target example.com -mode normal -NoDocker

# Docker mode (more tools available)
.\sniper.ps1 -target example.com -mode normal -UseDocker
```

---

## 🔧 Troubleshooting

### Common Issues
```powershell
# Check environment setup
.\setup-environment.ps1

# Verify PowerShell execution policy
Get-ExecutionPolicy
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# Test Docker connectivity
docker --version
docker ps
```

### Getting Help
- **Issues** - Report bugs via [GitHub Issues](https://github.com/Mevinb/sn1per-windows/issues)
- **Documentation** - Check the [Wiki](https://github.com/Mevinb/sn1per-windows/wiki)
- **Discussions** - Community support in [GitHub Discussions](https://github.com/Mevinb/sn1per-windows/discussions)

---

## 🙏 Credits & Attribution

### Original Project
- **Sn1per Community Edition** - [@xer0dayz](https://github.com/1N3) and the [Sn1per Security](https://sn1persecurity.com) team
- **Original Repository** - https://github.com/1N3/Sn1per
- **Official Website** - https://sn1persecurity.com

### Windows Port
- **Conversion & Enhancement** - Complete PowerShell port with Windows optimizations
- **Additional Features** - Docker integration, PowerShell modules, Windows-specific improvements
- **Security Audit** - Comprehensive security review for enterprise deployment

### Community
- Thanks to all contributors, testers, and the security community
- Special thanks to penetration testers who provided feedback and feature requests

---

## 📜 License

This project is licensed under the **GNU General Public License v3.0** - see the [LICENSE.md](LICENSE.md) file for details.

This Windows port maintains the same GPL v3 license as the original Sn1per project, ensuring continued open-source availability.

---

## 🔄 Version History

### Latest Release - v1.0.0 (September 2, 2025)
- Complete Windows PowerShell port
- All 17+ scan modes implemented
- Docker integration for Linux tools
- Professional documentation and security audit
- Enterprise-ready deployment

**Full changelog:** [CHANGELOG-WINDOWS.md](CHANGELOG-WINDOWS.md)

---

## 🚀 Contributing

We welcome contributions to improve the Windows port!

### Development Setup
```powershell
# Fork and clone the repository
git clone https://github.com/YourUsername/sn1per-windows.git
cd sn1per-windows

# Create feature branch
git checkout -b feature/new-feature

# Make changes and test
.\sniper.ps1 -target test.com -mode normal

# Submit pull request
```

### Contribution Guidelines
- Follow PowerShell best practices and coding standards
- Include comprehensive error handling and logging
- Test on both Windows 10 and Windows 11
- Document new features and update README
- Maintain backward compatibility where possible

---

<p align="center">
  <strong>🎯 Happy Hunting!</strong><br>
  <em>Professional penetration testing made accessible on Windows</em>
</p>

<p align="center">
  <strong>⭐ Star this repository</strong> | <strong>🍴 Fork for customization</strong> | <strong>🔔 Watch for updates</strong>
</p>

---

*Disclaimer: This tool is for authorized security testing only. Users are responsible for complying with applicable laws and regulations. Always obtain proper authorization before scanning systems you do not own.*

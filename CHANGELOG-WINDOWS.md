# Changelog - Sn1per Windows Port

All notable changes to the Windows PowerShell port of Sn1per will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-09-02

### Added - Initial Windows Port Release

#### Core Framework
- Complete PowerShell port of Sn1per Community Edition
- Full compatibility with all original Linux scan modes
- Native Windows PowerShell scanning engine
- Docker integration for Linux tool compatibility
- Multi-threaded scanning operations

#### Scan Modes (17+ modes implemented)
- **NORMAL** - Basic active/passive security scanning
- **STEALTH** - Non-intrusive scans to avoid WAF/IPS detection
- **FLYOVER** - Fast multi-threaded high-level reconnaissance
- **AIRSTRIKE** - Quick port and service enumeration
- **NUKE** - Full comprehensive security audit
- **DISCOVER** - Network discovery and enumeration
- **PORT** - Specific port vulnerability scanning
- **FULLPORTONLY** - Complete port scan (1-65535) with XML output
- **MASSPORTSCAN** - Mass port scanning across multiple targets
- **WEB** - Web application security scanning
- **MASSWEB** - Mass web application scanning
- **WEBPORTHTTP** - HTTP web scanning on specific ports
- **WEBPORTHTTPS** - HTTPS web scanning on specific ports  
- **WEBSCAN** - Full HTTP & HTTPS web application scanning
- **MASSWEBSCAN** - Mass web scanning across multiple targets
- **VULNSCAN** - Vulnerability scanning and assessment
- **MASSVULNSCAN** - Mass vulnerability scanning

#### Installation & Setup
- **install-windows.ps1** - Automated Windows installer with Chocolatey integration
- **setup-environment.ps1** - Environment validation and dependency checking
- **launcher.bat** - GUI launcher for easy Windows usage
- Windows Defender exclusion management for security tools
- Dependency installation (Nmap, Docker, Curl, Wget via Chocolatey)

#### Advanced Features
- **OSINT Collection** - Comprehensive intelligence gathering
- **Web Technology Detection** - Advanced web application fingerprinting
- **Multi-threading** - Concurrent operations for improved performance
- **Docker Integration** - Seamless Linux security tool usage via containers
- **PowerShell Modules** - Modular architecture with SniperWindows.psm1
- **Report Generation** - Professional HTML/XML security reports
- **Workspace Management** - Organized output directory structure

#### Security & Compliance
- Complete security audit of PowerShell code
- Safe administrator privilege usage (installation only)
- No malicious operations or backdoors
- Clean code suitable for enterprise environments
- Proper error handling and logging

#### Documentation
- **README-Windows.md** - Comprehensive Windows-specific documentation
- **sniper-windows.conf** - Windows-optimized configuration file
- Usage examples for all scan modes
- Installation guides and troubleshooting
- Security considerations and best practices

#### Configuration
- Windows-specific configuration management
- Customizable scan parameters and timing
- Docker integration toggle options
- Flexible installation paths and workspace directories
- Tool preference configuration

### Technical Details

#### PowerShell Compatibility
- Requires PowerShell 5.1 or higher
- Windows 10/11 compatibility tested
- Administrator privileges for installation only
- Execution policy handling

#### Docker Integration
- **docker-compose-windows.yml** - Windows-optimized container orchestration
- Automatic fallback to PowerShell-native scanning
- Container isolation for security tools
- Linux tool compatibility layer

#### Tool Integration
- **Nmap** - Network discovery and port scanning
- **Masscan** - High-speed port scanning
- **Gobuster** - Directory and file enumeration
- **SQLmap** - SQL injection testing
- **Nikto** - Web server vulnerability scanning
- **And many more security tools via Docker**

### Known Issues
- None reported in initial release

### Credits
- Original Sn1per by @xer0dayz (https://github.com/1N3/Sn1per)
- Sn1per Security team (https://sn1persecurity.com)
- Windows port development and testing community

---

## Future Releases

### Planned Features
- GUI interface for Windows users
- Additional PowerShell-native security modules
- Enhanced reporting with charts and graphs
- Integration with Windows security tools
- PowerShell Gallery module publication
- Automated update system

### Version Numbering
- **Major.Minor.Patch** (e.g., 1.0.0)
- Major: Breaking changes or major feature additions
- Minor: New features, scan modes, or enhancements
- Patch: Bug fixes, security updates, documentation improvements

---

*For the latest updates and releases, check the [GitHub repository](https://github.com/YourUsername/Sn1per-Windows)*

# Juno Cash Installation Wizard

Cross-platform graphical installation wizard for Juno Cash on macOS, Linux, and Windows.

## Features

- **Cross-platform**: Native support for macOS, Linux, and Windows
- **Automatic download**: Fetches the correct version from GitHub based on your system
- **Architecture detection**: Automatically detects x86_64 or arm64
- **Graphical interface**: User-friendly wizard interface (GTK or Tkinter)
- **Configuration**: Interactive RPC credential setup
- **Backup setup**: Configure automatic wallet backups
- **Path setup**: Automatically adds binaries to your PATH

## Quick Start

### Download Pre-built Packages

**macOS:**
- Download `juno-cash-installer-1.0.0-macos.dmg`
- Open and drag to Applications
- Run from Applications

**Linux:**
- **Debian/Ubuntu**: `juno-cash-installer_1.0.0_amd64.deb`
  ```bash
  sudo dpkg -i juno-cash-installer_1.0.0_amd64.deb
  ```
- **Fedora/RHEL**: `juno-cash-installer-1.0.0-1.x86_64.rpm`
  ```bash
  sudo rpm -i juno-cash-installer-1.0.0-1.x86_64.rpm
  ```
- **Generic**: `juno-cash-installer-1.0.0-linux.tar.gz`
  ```bash
  tar -xzf juno-cash-installer-1.0.0-linux.tar.gz
  cd juno-cash-installer-1.0.0-linux
  ./juno-cash-installer
  ```

**Windows:**
- Download `juno-cash-installer-1.0.0-windows-setup.exe`
- Run the installer
- Follow the wizard

### Build from Source

See [BUILD.md](docs/BUILD.md) for detailed build instructions.

## Installation Process

1. **Welcome**: Review system information
2. **Download**: Automatically downloads the correct Juno Cash binary from GitHub
3. **Configuration**: Set RPC username and password
4. **Backup**: Configure automatic wallet backups (optional)
5. **Install**: Install Juno Cash to your system
6. **Complete**: Installation summary and next steps

## What Gets Installed

### macOS
- Binaries: `~/Applications/JunoCash/bin/`
- Config: `~/.junocash/`
- PATH: Added to `~/.zshrc` or `~/.bash_profile`

### Linux
- Binaries: `~/.local/share/junocash/bin/`
- Config: `~/.junocash/`
- PATH: Added to `~/.bashrc` or `~/.profile`

### Windows
- Binaries: `%LOCALAPPDATA%\JunoCash\bin\`
- Config: `%APPDATA%\JunoCash\`
- PATH: Added to user PATH

## Requirements

### Runtime Requirements
- Python 3.6+ (for Python version)
- GTK+ 3.0 runtime (for C version, usually pre-installed on Linux)
- Internet connection (for downloading Juno Cash)

### Build Requirements
See [BUILD.md](docs/BUILD.md)

## Documentation

- [Build Instructions](docs/BUILD.md)
- [Packaging Guide](docs/PACKAGING.md)
- [Release Process](docs/RELEASE.md)
- [Troubleshooting](docs/TROUBLESHOOTING.md)

## License

MIT License - see [LICENSE](LICENSE) file for details.

## Support

- GitHub Issues: https://github.com/junocash/junocash-installer/issues
- Documentation: https://github.com/junocash/junocash-installer/wiki

## Version History

### 1.0.0 (Current)
- Initial release
- Cross-platform support (macOS, Linux, Windows)
- Automatic GitHub download
- RPC configuration wizard
- Backup setup
- PATH configuration

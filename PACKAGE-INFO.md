# Package Information

## Distribution Package Contents

This package contains everything needed to build, package, and distribute the Juno Cash Installation Wizard.

## Directory Structure

```
juno-cash-installer/
│
├── src/                          # Source code
│   ├── juno-cash-installer.py    # Python GUI version
│   ├── juno-installer.c          # C/GTK version
│   └── Makefile                  # Build configuration
│
├── scripts/                      # Build and packaging scripts
│   ├── build-all.sh             # Build binaries
│   ├── package-macos.sh         # Create macOS DMG
│   ├── package-linux.sh         # Create Linux packages
│   ├── package-windows.sh       # Create Windows installer
│   └── release.sh               # Full release build
│
├── packaging/                    # Platform-specific configs
│   ├── macos/                   # macOS packaging files
│   ├── linux/                   # Linux packaging files
│   └── windows/                 # Windows installer scripts
│
├── docs/                         # Documentation
│   ├── BUILD.md                 # Build instructions
│   ├── PACKAGING.md             # Packaging guide
│   └── TROUBLESHOOTING.md       # Troubleshooting
│
├── dist/                         # Build output (generated)
├── build/                        # Temporary files (generated)
├── release/                      # Release packages (generated)
│
├── README.md                     # Main documentation
├── LICENSE                       # MIT License
├── VERSION                       # Version number
├── METADATA.json                 # Package metadata
├── CHANGELOG.md                  # Version history
├── Makefile                      # Main build system
└── requirements.txt             # Python dependencies
```

## Build Outputs

After building, the following files are created in `dist/`:

### macOS
- `juno-cash-installer-1.0.0-macos.dmg` - Disk image installer
- `python-darwin-x86_64/juno-cash-installer` - Python binary
- `c-darwin-x86_64/juno-installer` - C binary

### Linux
- `juno-cash-installer_1.0.0_amd64.deb` - Debian package
- `juno-cash-installer-1.0.0-1.x86_64.rpm` - RPM package
- `juno-cash-installer-1.0.0-linux-amd64.tar.gz` - Tarball
- `python-linux-x86_64/juno-cash-installer` - Python binary
- `c-linux-x86_64/juno-installer` - C binary

### Windows
- `juno-cash-installer-1.0.0-windows-setup.exe` - NSIS installer
- `python-windows-x86_64/juno-cash-installer.exe` - Python binary
- `c-windows-x86_64/juno-installer.exe` - C binary

## Version Information

- **Current Version**: 1.0.0
- **Version File**: `VERSION`
- **Metadata**: `METADATA.json`

## Dependencies

### Runtime (for end users)
- Python 3.6+ (Python version only)
- GTK+ 3.0 runtime (C version, usually pre-installed)

### Build (for developers)
- Python 3.6+
- GTK+ 3.0 development libraries
- libcurl development libraries
- json-c development libraries
- PyInstaller (for Python builds)
- NSIS (for Windows installer, optional)

## License

MIT License - see `LICENSE` file.

## Support

- GitHub: https://github.com/junocash/junocash-installer
- Issues: https://github.com/junocash/junocash-installer/issues
- Documentation: See `docs/` directory

# Changelog

All notable changes to the Juno Cash Installer will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2024-01-XX

### Added
- Initial release
- Cross-platform support (macOS, Linux, Windows)
- Graphical installation wizard (GTK and Tkinter versions)
- Automatic GitHub download integration
- Architecture detection (x86_64, arm64)
- RPC configuration wizard
- Automatic wallet backup setup
- PATH configuration
- Platform-specific packaging:
  - macOS: DMG package
  - Linux: DEB, RPM, and tarball packages
  - Windows: NSIS installer script
- Build system with Makefile
- Release automation scripts
- Documentation

### Features
- Multi-page wizard interface
- Download progress tracking
- Secure password generation
- Installation logging
- Error handling and recovery

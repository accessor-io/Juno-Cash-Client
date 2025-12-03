# Quick Start Guide

Get started with the Juno Cash Installer in minutes!

## For End Users

### Download and Install

1. **Download** the installer for your platform:
   - macOS: `juno-cash-installer-1.0.0-macos.dmg`
   - Linux: `juno-cash-installer_1.0.0_amd64.deb` (Debian/Ubuntu)
   - Windows: `juno-cash-installer-1.0.0-windows-setup.exe`

2. **Install**:
   - **macOS**: Open DMG, drag to Applications
   - **Linux**: `sudo dpkg -i juno-cash-installer_1.0.0_amd64.deb`
   - **Windows**: Run the installer

3. **Run** the installer and follow the wizard

## For Developers

### Build from Source

```bash
# Clone or download the package
cd juno-cash-installer

# Build
make build

# Or use the script directly
./scripts/build-all.sh
```

### Create Distribution Packages

```bash
# Package for current platform
make package

# Or create full release
make release
```

## For Distributors

### Creating Releases

1. **Update version**:
   ```bash
   echo "1.0.1" > VERSION
   ```

2. **Build release**:
   ```bash
   ./scripts/release.sh
   ```

3. **Test packages** in `dist/` directory

4. **Create GitHub release** and upload packages

5. **Tag release**:
   ```bash
   git tag v1.0.1
   git push --tags
   ```

## Package Structure

```
juno-cash-installer/
├── src/              # Source code
├── scripts/          # Build and packaging scripts
├── packaging/        # Platform-specific packaging configs
├── docs/             # Documentation
├── dist/             # Build output
├── build/            # Temporary build files
└── release/          # Release packages
```

## Common Tasks

### Build Python Version
```bash
cd src
pyinstaller --onefile --windowed juno-cash-installer.py
```

### Build C Version
```bash
cd src
make
```

### Package macOS DMG
```bash
./scripts/package-macos.sh
```

### Package Linux DEB/RPM
```bash
./scripts/package-linux.sh
```

### Clean Build Artifacts
```bash
make clean
```

## Getting Help

- Documentation: See `docs/` directory
- Issues: GitHub Issues
- Build problems: See `docs/BUILD.md`

# Build Instructions

This document describes how to build the Juno Cash Installer from source.

## Prerequisites

### All Platforms

- Git
- Make
- C compiler (GCC or Clang)
- Python 3.6+ (for Python version)

### macOS

```bash
# Install Homebrew if not already installed
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install dependencies
brew install gtk+3 curl json-c pkg-config python3
pip3 install pyinstaller
```

### Linux (Ubuntu/Debian)

```bash
sudo apt-get update
sudo apt-get install -y \
    build-essential \
    libgtk-3-dev \
    libcurl4-openssl-dev \
    libjson-c-dev \
    pkg-config \
    python3 \
    python3-pip \
    python3-tk

pip3 install pyinstaller
```

### Linux (Fedora/RHEL)

```bash
sudo dnf install -y \
    gcc \
    make \
    gtk3-devel \
    libcurl-devel \
    json-c-devel \
    pkg-config \
    python3 \
    python3-pip \
    python3-tkinter

pip3 install pyinstaller
```

### Windows

1. Install MSYS2: https://www.msys2.org/
2. Install dependencies:
```bash
pacman -S mingw-w64-x86_64-gcc \
          mingw-w64-x86_64-gtk3 \
          mingw-w64-x86_64-curl \
          mingw-w64-x86_64-json-c \
          mingw-w64-x86_64-pkg-config \
          python3 \
          mingw-w64-x86_64-python3-pip

pip3 install pyinstaller
```

## Building

### Quick Build (Current Platform)

```bash
cd juno-cash-installer
./scripts/build-all.sh
```

This will:
1. Detect your platform and architecture
2. Build the Python version (PyInstaller)
3. Optionally build the C version (if dependencies available)

### Build Python Version Only

```bash
cd src
pyinstaller --onefile --windowed juno-cash-installer.py
```

Output: `dist/juno-cash-installer` (or `.exe` on Windows)

### Build C Version Only

```bash
cd src
make
```

Output: `juno-installer-*` (platform-specific)

### Cross-Platform Building

For building on one platform for another:

**macOS to Linux:**
- Use Docker or Linux VM
- Or use GitHub Actions (see `.github/workflows/`)

**Linux to Windows:**
- Use WINE or Windows VM
- Or use GitHub Actions

**Windows to Others:**
- Use WSL2 or Linux VM
- Or use GitHub Actions

## Packaging

### macOS DMG

```bash
./scripts/package-macos.sh
```

Creates: `dist/juno-cash-installer-1.0.0-macos.dmg`

### Linux DEB/RPM

```bash
./scripts/package-linux.sh
```

Creates:
- `dist/juno-cash-installer_1.0.0_amd64.deb`
- `dist/juno-cash-installer-1.0.0-1.x86_64.rpm`
- `dist/juno-cash-installer-1.0.0-linux-amd64.tar.gz`

### Windows Installer

```bash
./scripts/package-windows.sh
```

Then build with NSIS:
```bash
makensis packaging/windows/installer.nsi
```

## Full Release Build

```bash
./scripts/release.sh
```

This creates a complete release package with:
- All platform binaries
- Source code
- Documentation
- Checksums
- Release tarball

## Troubleshooting

### GTK not found
- Install GTK development packages
- Check `pkg-config --modversion gtk+-3.0`

### PyInstaller fails
- Ensure Python 3.6+
- Install: `pip3 install --upgrade pyinstaller`

### Build fails on macOS
- Install Xcode Command Line Tools: `xcode-select --install`
- Ensure Homebrew paths are in PATH

### Build fails on Windows
- Use MSYS2 MinGW64 terminal
- Ensure all dependencies are installed

## Development

For development, you can run the Python version directly:

```bash
python3 src/juno-cash-installer.py
```

No compilation needed for testing!

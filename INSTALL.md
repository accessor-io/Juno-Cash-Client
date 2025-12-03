# Installation Guide

## Installing Pre-built Packages

### macOS

1. Download `juno-cash-installer-1.0.0-macos.dmg`
2. Open the DMG file
3. Drag "Juno Cash Installer.app" to Applications
4. Open Applications and run "Juno Cash Installer"
5. Follow the installation wizard

**Alternative (Command Line):**
```bash
# Mount DMG
hdiutil attach juno-cash-installer-1.0.0-macos.dmg

# Copy to Applications
cp -R "/Volumes/Juno Cash Installer/Juno Cash Installer.app" /Applications/

# Unmount
hdiutil detach "/Volumes/Juno Cash Installer"
```

### Linux (Debian/Ubuntu)

**Using DEB package:**
```bash
sudo dpkg -i juno-cash-installer_1.0.0_amd64.deb

# If dependencies are missing:
sudo apt-get install -f
```

**Using tarball:**
```bash
tar -xzf juno-cash-installer-1.0.0-linux-amd64.tar.gz
cd juno-cash-installer-1.0.0-linux-amd64
./install.sh
```

### Linux (Fedora/RHEL)

**Using RPM package:**
```bash
sudo rpm -i juno-cash-installer-1.0.0-1.x86_64.rpm
```

### Windows

1. Download `juno-cash-installer-1.0.0-windows-setup.exe`
2. Run the installer
3. Follow the installation wizard
4. The installer will add the application to your Start Menu

**Alternative (Manual):**
```cmd
# Extract and copy to desired location
mkdir "%LOCALAPPDATA%\JunoCash\Installer"
copy juno-cash-installer.exe "%LOCALAPPDATA%\JunoCash\Installer\"
```

## Installing from Source

### Prerequisites

See `docs/BUILD.md` for detailed prerequisites.

### Quick Install

```bash
# Clone repository
git clone https://github.com/junocash/junocash-installer.git
cd junocash-installer

# Build
make build

# Install
make install
```

### Manual Build

**Python version:**
```bash
cd src
pip3 install pyinstaller
pyinstaller --onefile --windowed juno-cash-installer.py
sudo cp dist/juno-cash-installer /usr/local/bin/
```

**C version:**
```bash
cd src
make
sudo cp juno-installer /usr/local/bin/juno-cash-installer
```

## Verification

After installation, verify it works:

```bash
juno-cash-installer --version
# or
juno-cash-installer
```

## Uninstallation

### macOS

```bash
rm -rf /Applications/Juno\ Cash\ Installer.app
```

### Linux (DEB)

```bash
sudo dpkg -r juno-cash-installer
```

### Linux (RPM)

```bash
sudo rpm -e juno-cash-installer
```

### Windows

1. Open "Add or Remove Programs"
2. Find "Juno Cash Installer"
3. Click Uninstall

Or run:
```cmd
"%PROGRAMFILES%\JunoCash\Installer\uninst.exe"
```

## Troubleshooting

### "Command not found" after installation

**Linux/macOS:**
- Ensure `/usr/local/bin` is in your PATH
- Or add it: `export PATH="$PATH:/usr/local/bin"`
- Restart your terminal

**Windows:**
- The installer should add to PATH automatically
- If not, add manually in System Properties > Environment Variables

### Permission denied

**Linux/macOS:**
- Use `sudo` for system-wide installation
- Or install to user directory: `~/.local/bin`

### GUI doesn't appear

- Check if X11/display server is running (Linux)
- Ensure you're not running in SSH without X forwarding
- Check if tkinter/GTK is installed

See `docs/TROUBLESHOOTING.md` for more help.

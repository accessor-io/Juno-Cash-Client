#!/bin/bash
# Build script for all platforms and architectures

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION=$(cat "$PROJECT_ROOT/VERSION")
BUILD_DIR="$PROJECT_ROOT/build"
DIST_DIR="$PROJECT_ROOT/dist"

echo "=========================================="
echo "Juno Cash Installer Build System"
echo "Version: $VERSION"
echo "=========================================="
echo ""

# Load metadata
METADATA_FILE="$PROJECT_ROOT/METADATA.json"
BUILD_DATE=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
BUILD_COMMIT=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")

# Update metadata
if command -v jq &> /dev/null; then
    jq ".build_date = \"$BUILD_DATE\" | .build_commit = \"$BUILD_COMMIT\"" "$METADATA_FILE" > "$METADATA_FILE.tmp"
    mv "$METADATA_FILE.tmp" "$METADATA_FILE"
fi

# Create directories
mkdir -p "$BUILD_DIR" "$DIST_DIR"

# Detect current platform
OS=$(uname -s | tr '[:upper:]' '[:lower:]')
ARCH=$(uname -m)

# Normalize architecture
case "$ARCH" in
    x86_64|amd64)
        ARCH="x86_64"
        ;;
    arm64|aarch64)
        ARCH="arm64"
        ;;
    *)
        echo "WARNING: Unknown architecture: $ARCH"
        ARCH="x86_64"
        ;;
esac

echo "Building for: $OS $ARCH"
echo ""

# Build Python version with PyInstaller
build_python() {
    echo "Building Python version..."
    
    cd "$PROJECT_ROOT/src"
    
    if ! command -v pyinstaller &> /dev/null; then
        echo "Installing PyInstaller..."
        pip3 install pyinstaller
    fi
    
    # Build
    pyinstaller --onefile \
        --windowed \
        --name "juno-cash-installer" \
        --clean \
        --distpath "$DIST_DIR/python-$OS-$ARCH" \
        juno-cash-installer.py
    
    echo "Python build complete: $DIST_DIR/python-$OS-$ARCH/juno-cash-installer"
}

# Build C version
build_c() {
    echo "Building C version..."
    
    cd "$PROJECT_ROOT/src"
    
    # Check dependencies
    if ! pkg-config --exists gtk+-3.0 libcurl json-c 2>/dev/null; then
        echo "ERROR: Missing dependencies for C build"
        echo "Install: libgtk-3-dev libcurl4-openssl-dev libjson-c-dev"
        return 1
    fi
    
    # Build
    make clean 2>/dev/null || true
    make
    
    # Copy to dist
    mkdir -p "$DIST_DIR/c-$OS-$ARCH"
    cp juno-installer-* "$DIST_DIR/c-$OS-$ARCH/" 2>/dev/null || true
    cp juno-installer "$DIST_DIR/c-$OS-$ARCH/" 2>/dev/null || true
    
    echo "C build complete: $DIST_DIR/c-$OS-$ARCH/"
}

# Main build
echo "Select build type:"
echo "1) Python (PyInstaller)"
echo "2) C (GTK)"
echo "3) Both"
read -p "Choice [1-3]: " choice

case "$choice" in
    1)
        build_python
        ;;
    2)
        build_c
        ;;
    3)
        build_python
        build_c
        ;;
    *)
        echo "Invalid choice, building Python version..."
        build_python
        ;;
esac

echo ""
echo "Build complete!"
echo "Output directory: $DIST_DIR"

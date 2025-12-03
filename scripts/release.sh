#!/bin/bash
# Release script - creates distribution packages for all platforms

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION=$(cat "$PROJECT_ROOT/VERSION")

echo "=========================================="
echo "Juno Cash Installer Release Build"
echo "Version: $VERSION"
echo "=========================================="
echo ""

# Check if we're on a clean git state
if [ -d "$PROJECT_ROOT/.git" ]; then
    if ! git diff-index --quiet HEAD --; then
        echo "WARNING: Uncommitted changes detected"
        read -p "Continue anyway? [y/N] " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
fi

# Build all
echo "Step 1: Building binaries..."
"$SCRIPT_DIR/build-all.sh"

# Package for current platform
echo ""
echo "Step 2: Packaging for current platform..."

OS=$(uname -s)
case "$OS" in
    Darwin)
        "$SCRIPT_DIR/package-macos.sh"
        ;;
    Linux)
        "$SCRIPT_DIR/package-linux.sh"
        ;;
    *)
        echo "WARNING: Unknown platform, skipping packaging"
        ;;
esac

# Create release archive
echo ""
echo "Step 3: Creating release archive..."

RELEASE_DIR="$PROJECT_ROOT/release"
rm -rf "$RELEASE_DIR"
mkdir -p "$RELEASE_DIR"

# Copy distribution files
cp -r "$PROJECT_ROOT/dist"/* "$RELEASE_DIR/" 2>/dev/null || true

# Copy source files
mkdir -p "$RELEASE_DIR/src"
cp "$PROJECT_ROOT/src"/* "$RELEASE_DIR/src/" 2>/dev/null || true

# Copy documentation
cp "$PROJECT_ROOT/README.md" "$RELEASE_DIR/"
cp "$PROJECT_ROOT/LICENSE" "$RELEASE_DIR/"
cp "$PROJECT_ROOT/METADATA.json" "$RELEASE_DIR/"

# Create release notes
cat > "$RELEASE_DIR/RELEASE_NOTES.txt" <<EOF
Juno Cash Installer Release $VERSION
=====================================

Release Date: $(date '+%Y-%m-%d')

Files included:
- Installer binaries for all platforms
- Source code
- Documentation
- License

Installation:
See README.md for platform-specific installation instructions.

For more information:
https://github.com/junocash/junocash-installer
EOF

# Create checksums
echo ""
echo "Step 4: Creating checksums..."

cd "$RELEASE_DIR"
if command -v sha256sum &> /dev/null; then
    sha256sum * > SHA256SUMS 2>/dev/null || true
elif command -v shasum &> /dev/null; then
    shasum -a 256 * > SHA256SUMS 2>/dev/null || true
fi

# Create release tarball
echo ""
echo "Step 5: Creating release tarball..."

cd "$PROJECT_ROOT"
RELEASE_TARBALL="juno-cash-installer-${VERSION}-release.tar.gz"
tar -czf "$RELEASE_TARBALL" release/

echo ""
echo "=========================================="
echo "Release build complete!"
echo "=========================================="
echo ""
echo "Release directory: $RELEASE_DIR"
echo "Release tarball: $RELEASE_TARBALL"
echo ""
echo "Next steps:"
echo "1. Test the packages"
echo "2. Create GitHub release"
echo "3. Upload packages to release"
echo "4. Tag the release: git tag v$VERSION"

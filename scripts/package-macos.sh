#!/bin/bash
# Package macOS installer as DMG

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION=$(cat "$PROJECT_ROOT/VERSION")
DIST_DIR="$PROJECT_ROOT/dist"
PACKAGE_DIR="$PROJECT_ROOT/packaging/macos"

echo "Packaging macOS DMG..."
echo "Version: $VERSION"
echo ""

# Find the built binary
BINARY=""
if [ -f "$DIST_DIR/python-darwin-x86_64/juno-cash-installer" ]; then
    BINARY="$DIST_DIR/python-darwin-x86_64/juno-cash-installer"
elif [ -f "$DIST_DIR/python-darwin-arm64/juno-cash-installer" ]; then
    BINARY="$DIST_DIR/python-darwin-arm64/juno-cash-installer"
elif [ -f "$DIST_DIR/c-darwin-x86_64/juno-installer" ]; then
    BINARY="$DIST_DIR/c-darwin-x86_64/juno-installer"
elif [ -f "$DIST_DIR/c-darwin-arm64/juno-installer" ]; then
    BINARY="$DIST_DIR/c-darwin-arm64/juno-installer"
fi

if [ -z "$BINARY" ]; then
    echo "ERROR: No binary found. Build first with: ./scripts/build-all.sh"
    exit 1
fi

# Create app bundle structure
APP_NAME="Juno Cash Installer.app"
APP_DIR="$DIST_DIR/$APP_NAME"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

# Copy binary
cp "$BINARY" "$MACOS_DIR/juno-cash-installer"
chmod +x "$MACOS_DIR/juno-cash-installer"

# Create Info.plist
cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>juno-cash-installer</string>
    <key>CFBundleIdentifier</key>
    <string>com.junocash.installer</string>
    <key>CFBundleName</key>
    <string>Juno Cash Installer</string>
    <key>CFBundleVersion</key>
    <string>$VERSION</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleSignature</key>
    <string>????</string>
    <key>LSMinimumSystemVersion</key>
    <string>10.13</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

# Create DMG
DMG_NAME="juno-cash-installer-${VERSION}-macos.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"

echo "Creating DMG: $DMG_NAME"

# Remove old DMG
rm -f "$DMG_PATH"

# Create temporary directory for DMG contents
DMG_TEMP="$DIST_DIR/dmg_temp"
rm -rf "$DMG_TEMP"
mkdir -p "$DMG_TEMP"

# Copy app to temp directory
cp -R "$APP_DIR" "$DMG_TEMP/"

# Create Applications symlink
ln -s /Applications "$DMG_TEMP/Applications"

# Create README
cat > "$DMG_TEMP/README.txt" <<EOF
Juno Cash Installation Wizard
Version $VERSION

Installation:
1. Drag "Juno Cash Installer.app" to Applications
2. Open Applications and run "Juno Cash Installer"
3. Follow the installation wizard

For more information, visit:
https://github.com/junocash/junocash-installer
EOF

# Create DMG
hdiutil create -volname "Juno Cash Installer" \
    -srcfolder "$DMG_TEMP" \
    -ov -format UDZO \
    "$DMG_PATH"

# Cleanup
rm -rf "$DMG_TEMP"

echo ""
echo "DMG created: $DMG_PATH"
echo "Size: $(du -h "$DMG_PATH" | cut -f1)"

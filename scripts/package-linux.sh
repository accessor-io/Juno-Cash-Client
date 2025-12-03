#!/bin/bash
# Package Linux installer as DEB and RPM

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION=$(cat "$PROJECT_ROOT/VERSION")
DIST_DIR="$PROJECT_ROOT/dist"
PACKAGE_DIR="$PROJECT_ROOT/packaging/linux"

echo "Packaging Linux installer..."
echo "Version: $VERSION"
echo ""

# Detect architecture
ARCH=$(uname -m)
case "$ARCH" in
    x86_64|amd64)
        ARCH="amd64"
        RPM_ARCH="x86_64"
        ;;
    arm64|aarch64)
        ARCH="arm64"
        RPM_ARCH="aarch64"
        ;;
    *)
        echo "WARNING: Unknown architecture: $ARCH"
        ARCH="amd64"
        RPM_ARCH="x86_64"
        ;;
esac

# Find the built binary
BINARY=""
if [ -f "$DIST_DIR/python-linux-$ARCH/juno-cash-installer" ]; then
    BINARY="$DIST_DIR/python-linux-$ARCH/juno-cash-installer"
elif [ -f "$DIST_DIR/c-linux-$ARCH/juno-installer" ]; then
    BINARY="$DIST_DIR/c-linux-$ARCH/juno-installer"
fi

if [ -z "$BINARY" ]; then
    echo "ERROR: No binary found. Build first with: ./scripts/build-all.sh"
    exit 1
fi

# Package as DEB
package_deb() {
    echo "Creating DEB package..."
    
    DEB_NAME="juno-cash-installer_${VERSION}_${ARCH}.deb"
    DEB_DIR="$DIST_DIR/deb"
    rm -rf "$DEB_DIR"
    
    # Create DEB structure
    mkdir -p "$DEB_DIR/DEBIAN"
    mkdir -p "$DEB_DIR/usr/bin"
    mkdir -p "$DEB_DIR/usr/share/applications"
    mkdir -p "$DEB_DIR/usr/share/doc/juno-cash-installer"
    
    # Copy binary
    cp "$BINARY" "$DEB_DIR/usr/bin/juno-cash-installer"
    chmod +x "$DEB_DIR/usr/bin/juno-cash-installer"
    
    # Create desktop file
    cat > "$DEB_DIR/usr/share/applications/juno-cash-installer.desktop" <<EOF
[Desktop Entry]
Name=Juno Cash Installer
Comment=Installation wizard for Juno Cash
Exec=juno-cash-installer
Icon=application-x-executable
Terminal=false
Type=Application
Categories=Utility;
EOF
    
    # Create control file
    cat > "$DEB_DIR/DEBIAN/control" <<EOF
Package: juno-cash-installer
Version: $VERSION
Section: utils
Priority: optional
Architecture: $ARCH
Depends: libgtk-3-0, libcurl4
Maintainer: Juno Cash Team <team@junocash.org>
Description: Cross-platform installation wizard for Juno Cash
 A graphical installation wizard for installing and configuring
 Juno Cash on Linux systems.
Homepage: https://github.com/junocash/junocash-installer
EOF
    
    # Copy documentation
    cp "$PROJECT_ROOT/README.md" "$DEB_DIR/usr/share/doc/juno-cash-installer/"
    cp "$PROJECT_ROOT/LICENSE" "$DEB_DIR/usr/share/doc/juno-cash-installer/copyright"
    
    # Build DEB
    dpkg-deb --build "$DEB_DIR" "$DIST_DIR/$DEB_NAME"
    
    echo "DEB created: $DIST_DIR/$DEB_NAME"
}

# Package as RPM
package_rpm() {
    echo "Creating RPM package..."
    
    RPM_NAME="juno-cash-installer-${VERSION}-1.${RPM_ARCH}.rpm"
    RPM_DIR="$DIST_DIR/rpm"
    rm -rf "$RPM_DIR"
    
    # Create RPM structure
    mkdir -p "$RPM_DIR/BUILD"
    mkdir -p "$RPM_DIR/RPMS/$RPM_ARCH"
    mkdir -p "$RPM_DIR/SOURCES"
    mkdir -p "$RPM_DIR/SPECS"
    mkdir -p "$RPM_DIR/tmp/usr/bin"
    mkdir -p "$RPM_DIR/tmp/usr/share/applications"
    mkdir -p "$RPM_DIR/tmp/usr/share/doc/juno-cash-installer"
    
    # Copy binary
    cp "$BINARY" "$RPM_DIR/tmp/usr/bin/juno-cash-installer"
    chmod +x "$RPM_DIR/tmp/usr/bin/juno-cash-installer"
    
    # Create desktop file
    cat > "$RPM_DIR/tmp/usr/share/applications/juno-cash-installer.desktop" <<EOF
[Desktop Entry]
Name=Juno Cash Installer
Comment=Installation wizard for Juno Cash
Exec=juno-cash-installer
Icon=application-x-executable
Terminal=false
Type=Application
Categories=Utility;
EOF
    
    # Create spec file
    cat > "$RPM_DIR/SPECS/juno-cash-installer.spec" <<EOF
Name:           juno-cash-installer
Version:        $VERSION
Release:        1%{?dist}
Summary:        Installation wizard for Juno Cash
License:        MIT
URL:            https://github.com/junocash/junocash-installer
Source0:        %{name}-%{version}.tar.gz

BuildArch:      $RPM_ARCH
Requires:       gtk3 libcurl

%description
Cross-platform graphical installation wizard for installing and configuring
Juno Cash on Linux systems.

%prep
%setup -q

%build
# Binary is pre-built

%install
rm -rf %{buildroot}
cp -r %{_builddir}/../tmp/* %{buildroot}/

%files
/usr/bin/juno-cash-installer
/usr/share/applications/juno-cash-installer.desktop
/usr/share/doc/juno-cash-installer/

%changelog
* $(date '+%a %b %d %Y') Juno Cash Team <team@junocash.org> - $VERSION-1
- Initial release
EOF
    
    # Copy files
    cp -r "$RPM_DIR/tmp"/* "$RPM_DIR/BUILD/"
    cp "$PROJECT_ROOT/README.md" "$RPM_DIR/BUILD/usr/share/doc/juno-cash-installer/"
    cp "$PROJECT_ROOT/LICENSE" "$RPM_DIR/BUILD/usr/share/doc/juno-cash-installer/"
    
    # Build RPM (requires rpmbuild)
    if command -v rpmbuild &> /dev/null; then
        rpmbuild --define "_topdir $RPM_DIR" \
                 --define "_builddir $RPM_DIR/BUILD" \
                 --define "_rpmdir $RPM_DIR/RPMS" \
                 -bb "$RPM_DIR/SPECS/juno-cash-installer.spec"
        
        # Move RPM to dist
        mv "$RPM_DIR/RPMS/$RPM_ARCH"/*.rpm "$DIST_DIR/$RPM_NAME" 2>/dev/null || true
        echo "RPM created: $DIST_DIR/$RPM_NAME"
    else
        echo "WARNING: rpmbuild not found, skipping RPM package"
    fi
}

# Package as tarball
package_tarball() {
    echo "Creating tarball..."
    
    TARBALL_NAME="juno-cash-installer-${VERSION}-linux-${ARCH}.tar.gz"
    TARBALL_DIR="$DIST_DIR/tarball"
    rm -rf "$TARBALL_DIR"
    
    mkdir -p "$TARBALL_DIR/juno-cash-installer-$VERSION"
    
    # Copy binary
    cp "$BINARY" "$TARBALL_DIR/juno-cash-installer-$VERSION/juno-cash-installer"
    chmod +x "$TARBALL_DIR/juno-cash-installer-$VERSION/juno-cash-installer"
    
    # Copy documentation
    cp "$PROJECT_ROOT/README.md" "$TARBALL_DIR/juno-cash-installer-$VERSION/"
    cp "$PROJECT_ROOT/LICENSE" "$TARBALL_DIR/juno-cash-installer-$VERSION/"
    
    # Create install script
    cat > "$TARBALL_DIR/juno-cash-installer-$VERSION/install.sh" <<'EOF'
#!/bin/bash
# Installation script for tarball distribution

set -e

INSTALL_DIR="$HOME/.local/bin"
mkdir -p "$INSTALL_DIR"

cp juno-cash-installer "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/juno-cash-installer"

echo "Installed to: $INSTALL_DIR"
echo "Add to PATH: export PATH=\"\$PATH:$INSTALL_DIR\""
EOF
    chmod +x "$TARBALL_DIR/juno-cash-installer-$VERSION/install.sh"
    
    # Create tarball
    cd "$TARBALL_DIR"
    tar -czf "$DIST_DIR/$TARBALL_NAME" "juno-cash-installer-$VERSION"
    
    echo "Tarball created: $DIST_DIR/$TARBALL_NAME"
}

# Build packages
if command -v dpkg-deb &> /dev/null; then
    package_deb
fi

if command -v rpmbuild &> /dev/null; then
    package_rpm
fi

package_tarball

echo ""
echo "Packaging complete!"

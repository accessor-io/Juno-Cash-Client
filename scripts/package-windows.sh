#!/bin/bash
# Package Windows installer (requires NSIS or InnoSetup)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION=$(cat "$PROJECT_ROOT/VERSION")
DIST_DIR="$PROJECT_ROOT/dist"
PACKAGE_DIR="$PROJECT_ROOT/packaging/windows"

echo "Packaging Windows installer..."
echo "Version: $VERSION"
echo ""

# Note: This script generates NSIS installer script
# Requires NSIS to be installed: https://nsis.sourceforge.io/

# Find the built binary
BINARY=""
if [ -f "$DIST_DIR/python-windows-x86_64/juno-cash-installer.exe" ]; then
    BINARY="$DIST_DIR/python-windows-x86_64/juno-cash-installer.exe"
elif [ -f "$DIST_DIR/c-windows-x86_64/juno-installer.exe" ]; then
    BINARY="$DIST_DIR/c-windows-x86_64/juno-installer.exe"
fi

if [ -z "$BINARY" ]; then
    echo "ERROR: No binary found. Build first with: ./scripts/build-all.sh"
    exit 1
fi

# Create NSIS installer script
NSIS_SCRIPT="$PACKAGE_DIR/installer.nsi"
mkdir -p "$PACKAGE_DIR"

cat > "$NSIS_SCRIPT" <<EOF
; Juno Cash Installer NSIS Script
; Generated automatically

!define PRODUCT_NAME "Juno Cash Installer"
!define PRODUCT_VERSION "$VERSION"
!define PRODUCT_PUBLISHER "Juno Cash Team"
!define PRODUCT_WEB_SITE "https://github.com/junocash/junocash-installer"
!define PRODUCT_DIR_REGKEY "Software\Microsoft\Windows\CurrentVersion\App Paths\juno-cash-installer.exe"
!define PRODUCT_UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${PRODUCT_NAME}"
!define PRODUCT_UNINST_ROOT_KEY "HKLM"

; MUI 1.67 compatible ------
!include "MUI2.nsh"

; MUI Settings
!define MUI_ABORTWARNING
!define MUI_ICON "\${NSISDIR}\Contrib\Graphics\Icons\modern-install.ico"
!define MUI_UNICON "\${NSISDIR}\Contrib\Graphics\Icons\modern-uninstall.ico"

; Welcome page
!insertmacro MUI_PAGE_WELCOME
; License page
!insertmacro MUI_PAGE_LICENSE "$PROJECT_ROOT/LICENSE"
; Directory page
!insertmacro MUI_PAGE_DIRECTORY
; Instfiles page
!insertmacro MUI_PAGE_INSTFILES
; Finish page
!define MUI_FINISHPAGE_RUN "\$INSTDIR\juno-cash-installer.exe"
!insertmacro MUI_PAGE_FINISH

; Uninstaller pages
!insertmacro MUI_UNPAGE_INSTFILES

; Language files
!insertmacro MUI_LANGUAGE "English"

; MUI end ------

Name "\${PRODUCT_NAME} \${PRODUCT_VERSION}"
OutFile "$DIST_DIR/juno-cash-installer-${VERSION}-windows-setup.exe"
InstallDir "\$PROGRAMFILES\JunoCash\Installer"
InstallDirRegKey HKLM "\${PRODUCT_DIR_REGKEY}" ""
ShowInstDetails show
ShowUnInstDetails show

Section "MainSection" SEC01
  SetOutPath "\$INSTDIR"
  SetOverwrite ifnewer
  
  File "$BINARY"
  
  ; Create shortcuts
  CreateDirectory "\$SMPROGRAMS\Juno Cash"
  CreateShortCut "\$SMPROGRAMS\Juno Cash\Juno Cash Installer.lnk" "\$INSTDIR\juno-cash-installer.exe"
  CreateShortCut "\$DESKTOP\Juno Cash Installer.lnk" "\$INSTDIR\juno-cash-installer.exe"
  
  ; Add to PATH
  EnVar::SetHKLM
  EnVar::AddValue "PATH" "\$INSTDIR"
SectionEnd

Section -AdditionalIcons
  WriteIniStr "\$INSTDIR\${PRODUCT_NAME}.url" "InternetShortcut" "URL" "\${PRODUCT_WEB_SITE}"
  CreateShortCut "\$SMPROGRAMS\Juno Cash\Website.lnk" "\$INSTDIR\${PRODUCT_NAME}.url"
  CreateShortCut "\$SMPROGRAMS\Juno Cash\Uninstall.lnk" "\$INSTDIR\uninst.exe"
SectionEnd

Section -Post
  WriteUninstaller "\$INSTDIR\uninst.exe"
  WriteRegStr HKLM "\${PRODUCT_DIR_REGKEY}" "" "\$INSTDIR\juno-cash-installer.exe"
  WriteRegStr \${PRODUCT_UNINST_ROOT_KEY} "\${PRODUCT_UNINST_KEY}" "DisplayName" "\$(^Name)"
  WriteRegStr \${PRODUCT_UNINST_ROOT_KEY} "\${PRODUCT_UNINST_KEY}" "UninstallString" "\$INSTDIR\uninst.exe"
  WriteRegStr \${PRODUCT_UNINST_ROOT_KEY} "\${PRODUCT_UNINST_KEY}" "DisplayIcon" "\$INSTDIR\juno-cash-installer.exe"
  WriteRegStr \${PRODUCT_UNINST_ROOT_KEY} "\${PRODUCT_UNINST_KEY}" "DisplayVersion" "\${PRODUCT_VERSION}"
  WriteRegStr \${PRODUCT_UNINST_ROOT_KEY} "\${PRODUCT_UNINST_KEY}" "URLInfoAbout" "\${PRODUCT_WEB_SITE}"
SectionEnd

Function un.onUninstSuccess
  HideWindow
  MessageBox MB_ICONINFORMATION|MB_OK "\$(^Name) was successfully removed from your computer."
FunctionEnd

Function un.onInit
  MessageBox MB_ICONQUESTION|MB_YESNO|MB_DEFBUTTON2 "Are you sure you want to completely remove \$(^Name) and all of its components?" IDYES +2
  Abort
FunctionEnd

Section Uninstall
  Delete "\$INSTDIR\${PRODUCT_NAME}.url"
  Delete "\$INSTDIR\uninst.exe"
  Delete "\$INSTDIR\juno-cash-installer.exe"
  
  Delete "\$SMPROGRAMS\Juno Cash\Uninstall.lnk"
  Delete "\$SMPROGRAMS\Juno Cash\Website.lnk"
  Delete "\$SMPROGRAMS\Juno Cash\Juno Cash Installer.lnk"
  Delete "\$DESKTOP\Juno Cash Installer.lnk"
  
  RMDir "\$SMPROGRAMS\Juno Cash"
  RMDir "\$INSTDIR"
  
  ; Remove from PATH
  EnVar::SetHKLM
  EnVar::DeleteValue "PATH" "\$INSTDIR"
  
  DeleteRegKey \${PRODUCT_UNINST_ROOT_KEY} "\${PRODUCT_UNINST_KEY}"
  DeleteRegKey HKLM "\${PRODUCT_DIR_REGKEY}"
  SetAutoClose true
SectionEnd
EOF

echo "NSIS script created: $NSIS_SCRIPT"
echo ""
echo "To build the installer, run:"
echo "  makensis $NSIS_SCRIPT"
echo ""
echo "Or install NSIS and run the build script."

# Create simple batch installer as alternative
cat > "$DIST_DIR/install-windows.bat" <<EOF
@echo off
echo Installing Juno Cash Installer...
mkdir "%LOCALAPPDATA%\JunoCash\Installer" 2>nul
copy "$BINARY" "%LOCALAPPDATA%\JunoCash\Installer\juno-cash-installer.exe"
echo Installation complete!
echo Run: "%LOCALAPPDATA%\JunoCash\Installer\juno-cash-installer.exe"
pause
EOF

echo "Simple batch installer created: $DIST_DIR/install-windows.bat"

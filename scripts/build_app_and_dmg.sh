#!/usr/bin/env bash
set -euo pipefail

APP_NAME="MusifyForMAC"
EXEC_NAME="Musify"
BUILD_DIR=".build/release"
APP_BUNDLE="${BUILD_DIR}/${APP_NAME}.app"
DMG_PATH="${BUILD_DIR}/${APP_NAME}.dmg"

echo "Building ${APP_NAME} (release)..."
swift build -c release

rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

cp "${BUILD_DIR}/${EXEC_NAME}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
if [ -d "${BUILD_DIR}/Musify_MusifyCore.bundle" ]; then
    cp -R "${BUILD_DIR}/Musify_MusifyCore.bundle" "${APP_BUNDLE}/Contents/Resources/"
fi
if [ -f "Sources/MusifyCore/Resources/AppIcon.icns" ]; then
    cp "Sources/MusifyCore/Resources/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
fi

cat > "${APP_BUNDLE}/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>MusifyForMAC</string>
    <key>CFBundleIdentifier</key>
    <string>com.musifyformac.macos</string>
    <key>CFBundleName</key>
    <string>MusifyForMAC</string>
    <key>CFBundleDisplayName</key>
    <string>MusifyForMAC</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <true/>
    </dict>
</dict>
</plist>
EOF

if [ -n "${DEVELOPER_ID:-}" ]; then
    codesign --force --deep --options runtime --sign "${DEVELOPER_ID}" "${APP_BUNDLE}"
else
    codesign --force --deep --sign - "${APP_BUNDLE}"
fi

rm -f "${DMG_PATH}"
hdiutil create -volname "${APP_NAME}" -srcfolder "${APP_BUNDLE}" -ov -format UDZO "${DMG_PATH}"
echo "Created ${APP_BUNDLE} and ${DMG_PATH}"

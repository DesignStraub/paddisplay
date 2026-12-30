#!/bin/zsh
# ./scripts/build.sh            build and check  → build/PadDisplay.app
# ./scripts/build.sh --install  … and copy it to /Applications
set -e
cd "$(dirname "$0")/.."
VERSION=1.0.0
APP=build/PadDisplay.app
rm -rf build
mkdir -p $APP/Contents/MacOS $APP/Contents/Resources

swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos14.0" \
  -import-objc-header Sources/Bridge.h Sources/*.swift -o $APP/Contents/MacOS/PadDisplay
swift scripts/icon.swift build/icon.iconset
iconutil -c icns build/icon.iconset -o $APP/Contents/Resources/AppIcon.icns

cat > $APP/Contents/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.oneplanetonehumanity.paddisplay</string>
<key>CFBundleName</key><string>PadDisplay</string>
<key>CFBundleExecutable</key><string>PadDisplay</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>de</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
codesign --force -s - $APP
$APP/Contents/MacOS/PadDisplay --check

if [[ "$1" == "--install" ]]; then
  rm -rf /Applications/PadDisplay.app
  cp -R $APP /Applications/
  echo "Installed: /Applications/PadDisplay.app"
else
  echo "Built: $PWD/$APP"
fi

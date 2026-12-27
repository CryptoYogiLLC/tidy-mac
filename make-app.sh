#!/bin/sh
# Builds tidy and wraps it as Tidy.app beside this script. Nothing is installed elsewhere.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cd "$here"
blood build -o tidy
app="$here/Tidy.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp tidy "$app/Contents/MacOS/tidy"
cat > "$app/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Tidy</string>
  <key>CFBundleIdentifier</key><string>local.tidy</string>
  <key>CFBundleExecutable</key><string>tidy</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - "$app"
echo "Built $app"

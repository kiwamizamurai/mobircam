#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
version=${VERSION:-0.1.0}
set -- -c release
[ -n "${UNIVERSAL:-}" ] && set -- "$@" --arch arm64 --arch x86_64
swift build "$@"
bin=$(swift build "$@" --show-bin-path)
app=dist/mobircam.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp assets/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
for language in ja en zh-Hans ko; do mkdir -p "$app/Contents/Resources/$language.lproj"; done
cp "$bin/mobircam" "$app/Contents/MacOS/mobircam"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleLocalizations</key><array><string>ja</string><string>en</string><string>zh-Hans</string><string>ko</string></array>
<key>NSHumanReadableCopyright</key><string>GPL-3.0</string>
<key>CFBundleName</key><string>mobircam</string>
<key>CFBundleIdentifier</key><string>dev.mobircam.app</string>
<key>CFBundleExecutable</key><string>mobircam</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
echo "$app"

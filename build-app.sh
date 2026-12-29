#!/bin/bash
# Rebuild "Give Flower a Change.app" from the sketch sources in this folder.
#
# It needs the Processing 4 IDE app (processing-java CLI) and the Minim library:
#   - ~/Applications/Processing.app             (Processing 4.5.8, macOS arm64)
#   - ~/Documents/Processing/libraries/minim    (Minim 2.2.2, contributes layout)
#
# Output: ~/Applications/Give Flower a Change.app  (self-contained: bundled JDK,
#         sketch jars, and Audio/ so it opens with a double-click, no IDE needed)
set -euo pipefail

SKETCH_DIR="$(cd "$(dirname "$0")" && pwd)"
SKETCH_NAME="Give_flower_a_change"
APP_NAME="Give Flower a Change.app"
DEST="$HOME/Applications/$APP_NAME"
PROC="$HOME/Applications/Processing.app"
MINIM="$HOME/Documents/Processing/libraries/minim/library"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/gfac-build.XXXXXX")"

[ -d "$PROC" ] || { echo "missing $PROC"; exit 1; }
[ -f "$MINIM/minim.jar" ] || { echo "missing minim at $MINIM"; exit 1; }

# 1. Work on an APFS clone of Processing (instant, no extra disk): the 4.5.8
#    jpackage build names its JDK folder "jdk" but the exporter looks for
#    "jdk-*", so add an alias inside the clone only.
cp -Rc "$PROC" "$WORK/ProcBuild.app"
ln -s jdk "$WORK/ProcBuild.app/Contents/app/resources/jdk-build"

# 2. Export a Processing application bundle (stub + jars).
"$WORK/ProcBuild.app/Contents/MacOS/Processing" cli \
  --sketch="$SKETCH_DIR" --output="$WORK/export" --force --export

# 3. Assemble our own bundle: the stub the exporter writes cannot find the
#    bundled JDK on macOS arm64, so use a shell launcher + bundled runtime.
rm -rf "$DEST"
APP="$WORK/$APP_NAME"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp -Rc "$WORK/export/$SKETCH_NAME.app/Contents/Java" "$APP/Contents/Java"
cp -Rc "$WORK/ProcBuild.app/Contents/app/resources/jdk" "$APP/Contents/runtime"
rm -rf "$APP/Contents/runtime/"{jmods,legal,man,include}
mkdir -p "$APP/Contents/Java/Audio"
cp "$SKETCH_DIR"/Audio/*.mp3 "$APP/Contents/Java/Audio/"

cat > "$APP/Contents/MacOS/launch" <<'EOF'
#!/bin/bash
CONTENTS="$(cd "$(dirname "$0")/.." && pwd)"
cd "$CONTENTS/Java" || exit 1
exec "$CONTENTS/runtime/bin/java" \
  -Xdock:name="Give Flower a Change" \
  -Xdock:icon="$CONTENTS/Resources/icon.icns" \
  -Djava.library.path="$CONTENTS/Java" \
  -Dapple.laf.useScreenMenuBar=true \
  -cp "$CONTENTS/Java/*" \
  Give_flower_a_change "$@"
EOF
chmod +x "$APP/Contents/MacOS/launch"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>English</string>
  <key>CFBundleExecutable</key><string>launch</string>
  <key>CFBundleIdentifier</key><string>org.meletis.give-flower-a-change</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>Give Flower a Change</string>
  <key>CFBundleDisplayName</key><string>Give Flower a Change</string>
  <key>CFBundleIconFile</key><string>icon.icns</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSMicrophoneUsageDescription</key>
  <string>Give Flower a Change opens an audio input line for beat detection while it runs.</string>
</dict>
</plist>
EOF

# 4. Icon (reuse the shipped one if present, else render from a journal shot).
if [ -f "$SKETCH_DIR/AppIcon.icns" ]; then
  cp "$SKETCH_DIR/AppIcon.icns" "$APP/Contents/Resources/icon.icns"
elif [ -f "$SKETCH_DIR/Journal/Day_03.png" ]; then
  SET="$WORK/AppIcon.iconset"; mkdir -p "$SET"
  for s in 16 32 128 256 512; do
    sips -z $s $s "$SKETCH_DIR/Journal/Day_03.png" --out "$SET/icon_${s}x${s}.png" >/dev/null
    d=$((s*2)); sips -z $d $d "$SKETCH_DIR/Journal/Day_03.png" --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$SET" -o "$APP/Contents/Resources/icon.icns"
fi

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

mkdir -p "$HOME/Applications"
mv "$APP" "$DEST"
rm -rf "$WORK"
echo "built: $DEST"

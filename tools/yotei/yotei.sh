#!/bin/sh
# 使い方: sh tools/yotei/yotei.sh start | stop | check
set -eu
DIR=$(cd "$(dirname "$0")" && pwd)
BUILD="$DIR/build"
BUNDLE="$BUILD/Yotei.app"
APP="$BUNDLE/Contents/MacOS/yotei"

build() {
    [ -x "$APP" ] && [ "$APP" -nt "$DIR/main.swift" ] && return
    # 途中の物もこの場所の中に置く
    mkdir -p "$BUILD/tmp" "$BUNDLE/Contents/MacOS"
    # カレンダーの許可を聞くには、理由を書いたアプリの形が要る
    cat > "$BUNDLE/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.neko-juku.yotei</string>
<key>CFBundleName</key><string>予定の猫</string>
<key>CFBundleExecutable</key><string>yotei</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSCalendarsFullAccessUsageDescription</key><string>次の予定の名前と時刻を、画面の隅の猫が出すために読みます。書きかえはしません。</string>
</dict></plist>
P
    TMPDIR="$BUILD/tmp" swiftc -O -module-cache-path "$DIR/../cache" "$DIR/main.swift" -o "$APP"
    codesign --force --sign - "$BUNDLE"
}

case "${1:-}" in
start)
    if pgrep -f "^$APP" >/dev/null; then echo "予定の猫はもういます"; exit 0; fi
    build
    open -g "$BUNDLE"
    echo "予定の猫が来ました"
    ;;
stop)
    if pkill -f "^$APP"; then echo "予定の猫は休みました"; else echo "予定の猫はいません"; fi
    ;;
check)
    build
    "$APP" --check
    ;;
*)
    echo "使い方: sh tools/yotei/yotei.sh start | stop | check"; exit 1
    ;;
esac

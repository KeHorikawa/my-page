#!/bin/sh
# 使い方: sh tools/pomodoro/pomodoro.sh start | stop | check
set -eu
DIR=$(cd "$(dirname "$0")" && pwd)
BUILD="$DIR/build"
APP="$BUILD/pomodoro"

build() {
    [ -x "$APP" ] && [ "$APP" -nt "$DIR/main.swift" ] && return
    # 途中の物もこの場所の中に置く
    mkdir -p "$BUILD/tmp"
    TMPDIR="$BUILD/tmp" swiftc -O -module-cache-path "$DIR/../cache" "$DIR/main.swift" -o "$APP"
}

case "${1:-}" in
start)
    if pgrep -xf "$APP" >/dev/null; then echo "窓はもう出ています"; exit 0; fi
    build
    nohup "$APP" >/dev/null 2>&1 </dev/null &
    echo "窓を出しました"
    ;;
stop)
    if pkill -xf "$APP"; then echo "窓を閉じました"; else echo "窓は出ていません"; fi
    ;;
check)
    build
    "$APP" --check
    ;;
*)
    echo "使い方: sh tools/pomodoro/pomodoro.sh start | stop | check"; exit 1
    ;;
esac

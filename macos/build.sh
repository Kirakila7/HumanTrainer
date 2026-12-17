#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
app="$tmp/HumanTrainer.app"
res="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$res"
cp macos/questions.en.json "$res/"
cp assets/mascot-claude* assets/CREDITS.md LICENSE "$res/"
node -p "JSON.stringify(require('./core.js').topics)" > "$res/questions.json"
node macos/sound.cjs "$res/snap.wav"
export MACOSX_DEPLOYMENT_TARGET=13.0
swiftc -target "$(uname -m)-apple-macosx13.0" macos/Cycle.swift macos/Language.swift macos/Dialogue.swift macos/DialogueTests.swift macos/Tests.swift -o "$tmp/tests"
"$tmp/tests" "$res/questions.json" "$res/questions.en.json"
swiftc -target "$(uname -m)-apple-macosx13.0" -O -whole-module-optimization macos/Cycle.swift macos/Language.swift macos/Dialogue.swift macos/Desktop.swift macos/Console.swift macos/Companion.swift macos/ChatView.swift -o "$app/Contents/MacOS/HumanTrainer"
cp macos/Info.plist "$app/Contents/"
icons="$tmp/App.iconset"
mkdir "$icons"
for size in 16 32 128 256 512; do
    for mult in 1 2; do
        suffix=""
        if [[ "$mult" == 2 ]]; then suffix="@2x"; fi
        pixels=$((size*mult))
        sips -s format png -z "$pixels" "$pixels" assets/mascot-claude.png --out "$icons/icon_${size}x${size}$suffix.png" >/dev/null
    done
done
iconutil -c icns "$icons" -o "$res/App.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --norsrc --keepParent "$app" dist/HumanTrainer-Mac.zip
du -sh dist/HumanTrainer-Mac.zip

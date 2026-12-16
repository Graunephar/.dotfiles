#!/bin/zsh
# Build ~/Applications/VNCDictation.app from misc/vnc-dictation.applescript.
# Rebuilding changes the app's signature, so macOS asks for Accessibility again.
set -e
src="${0:A:h}/vnc-dictation.applescript"
app="$HOME/Applications/VNCDictation.app"
mkdir -p "$HOME/Applications"
rm -rf "$app"
osacompile -s -o "$app" "$src"                                  # -s: stay-open, so the idle loop runs
plutil -replace LSUIElement -bool true "$app/Contents/Info.plist" # no Dock icon
plutil -replace CFBundleIdentifier -string dk.graunephar.vnc-dictation "$app/Contents/Info.plist"
codesign --force --sign - "$app"                                # re-sign after editing Info.plist
echo "built $app"

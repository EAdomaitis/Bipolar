#!/bin/sh
# quiet.sh <Godot's arguments>: runs Godot without taking the keyboard or covering other windows. Used by every filming script here.
H="$(cd "$(dirname "$0")" && pwd)"; Q="$H/../../../builds/video_library/quiet"; A="$Q/GodotFilm.app"; V="$(/Applications/Godot.app/Contents/MacOS/Godot --version)"
if [ "$(cat "$Q/made" 2>/dev/null)" != "$V $(cksum < "$H/quiet.m")" ]; then
	rm -rf "$A"; mkdir -p "$Q"; cp -Rc /Applications/Godot.app "$A" && /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.local.godotfilm" -c "Set :CFBundleName GodotFilm" -c "Add :LSUIElement bool true" "$A/Contents/Info.plist" \
		&& codesign --force --deep -s - "$A" 2>/dev/null && clang -dynamiclib -fobjc-arc -framework AppKit -o "$Q/quiet.dylib" "$H/quiet.m" && echo "$V $(cksum < "$H/quiet.m")" > "$Q/made" || { echo "quiet.sh could not make its copy of Godot" >&2; exit 1; }
fi
DYLD_INSERT_LIBRARIES="$Q/quiet.dylib" exec "$A/Contents/MacOS/Godot" "$@"

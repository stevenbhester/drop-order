#!/bin/zsh
# Builds Last Mile for Android and, if a phone's plugged in (USB debugging on), installs and opens it.
#   tools/android_build.sh              a release build (signed with the upload key) -> build/android/LastMile.apk
#   tools/android_build.sh --debug      a debug build (the standard debug key)
#   tools/android_build.sh --no-install just build it
#
# Needs: Java 17 and the Android SDK (Godot's Editor Settings point at them), Godot's 4.7.2 Android templates,
# and for release builds the upload key: ~/.lastmile_android/upload.keystore, whose path, alias and password
# are in ~/.lastmile_android/keystore.env (kept out of the repo; back both up somewhere safe). Google Play keeps
# the real signing key (Play App Signing): this one only uploads.
#
# (An APK for phones. Google Play wants an app bundle (.aab), which needs Godot's Gradle build: that comes with
# the first Play upload.)
set -e
cd "${0:A:h}/.."
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
ADB=${ADB:-$HOME/Library/Android/sdk/platform-tools/adb}
OUT=build/android/LastMile.apk
MODE=release
INSTALL=1
for a in "$@"; do
	case $a in
		--debug) MODE=debug ;;
		--no-install) INSTALL=0 ;;
		*) echo "Unknown option: $a" >&2; exit 2 ;;
	esac
done
mkdir -p build/android
if [[ $MODE == release ]]; then
	ENV=$HOME/.lastmile_android/keystore.env
	[[ -f $ENV ]] || { echo "No upload key: $ENV is missing." >&2; exit 1; }
	set -a; source $ENV; set +a
fi
echo "==> Exporting ($MODE) to $OUT (log: build/android/export.log)"
$GODOT --headless --path . --export-$MODE "Android" $OUT > build/android/export.log 2>&1 || { grep -iE "error" build/android/export.log | head -20; exit 1; }
[[ -f $OUT ]] || { grep -iE "error" build/android/export.log | head -20; exit 1; }
echo "    $(du -h $OUT | cut -f1)"
if [[ $INSTALL == 1 ]]; then
	$ADB start-server > /dev/null 2>&1          # (so a freshly started adb sees the phone, or an emulator)
	if [[ -z "$($ADB devices | sed -n '2,$p' | grep -w device)" ]]; then
		echo "==> No Android phone plugged in (with USB debugging on): built, not installed."
		exit 0
	fi
	echo "==> Installing"
	$ADB install -r $OUT
	$ADB shell monkey -p com.stevenhester.lastmile -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
	echo "==> Installed and opened."
fi

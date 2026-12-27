#!/bin/bash
set -euo pipefail
BASE="$(cd "$(dirname "$0")" && pwd)"
: "${THEOS:?Set THEOS to a working Theos checkout}"
: "${SDKROOT:?Set SDKROOT to an iPhoneOS SDK path}"
command -v ldid >/dev/null || { echo 'ldid is required for signing' >&2; exit 1; }
make -C "$BASE/Prefs" clean all ARCHS=arm64
BUNDLE="$BASE/Prefs/.theos/obj/debug/arm64/LaoBeiBeiClickerPrefs.bundle"
mkdir -p "$BASE/packaging/Library/PreferenceBundles/LaoBeiBeiClickerPrefs.bundle"
cp -R "$BUNDLE/"* "$BASE/packaging/Library/PreferenceBundles/LaoBeiBeiClickerPrefs.bundle/"
# The original tweak binary must ship beside its TweakInject filter.
cp "$BASE/tweak/LaoBeiBeiClicker.dylib" "$BASE/packaging/usr/lib/TweakInject/LaoBeiBeiClicker.dylib"
ldid -S -Cadhoc "$BASE/packaging/Library/PreferenceBundles/LaoBeiBeiClickerPrefs.bundle/LaoBeiBeiClickerPrefs"
chmod 644 "$BASE/packaging/usr/lib/TweakInject/LaoBeiBeiClicker.plist"
mkdir -p "$BASE/packaging/Library/MobileSubstrate"
ln -sfn ../../usr/lib/TweakInject "$BASE/packaging/Library/MobileSubstrate/DynamicLibraries"
dpkg-deb --build --root-owner-group "$BASE/packaging" "$BASE/com.laobeibei.clicker_5.0.2-2_iphoneos-arm64e.deb"
dpkg-deb --info "$BASE/com.laobeibei.clicker_5.0.2-2_iphoneos-arm64e.deb"
dpkg-deb --contents "$BASE/com.laobeibei.clicker_5.0.2-2_iphoneos-arm64e.deb"
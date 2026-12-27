#!/bin/bash
# 需要按 README 编译出 /tmp/LBBPrefs_fat 后执行本脚本
set -e
BASE="$(cd "$(dirname "$0")" && pwd)"
cp /tmp/LBBPrefs_fat "$BASE/packaging/Library/PreferenceBundles/LaoBeiBeiClickerPrefs.bundle/LaoBeiBeiClickerPrefs"
chmod 755 "$BASE/packaging/Library/PreferenceBundles/LaoBeiBeiClickerPrefs.bundle/LaoBeiBeiClickerPrefs"
chmod 666 "$BASE/packaging/usr/lib/TweakInject/LaoBeiBeiClicker.plist"
mkdir -p "$BASE/packaging/Library/MobileSubstrate"
ln -sfn ../../usr/lib/TweakInject "$BASE/packaging/Library/MobileSubstrate/DynamicLibraries"
dpkg-deb --build --root-owner-group "$BASE/packaging" "$BASE/com.laobeibei.clicker_5.0.2-1_iphoneos-arm64e.deb"

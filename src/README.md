# 老贝贝连点器 5.0.2 豆包修改版 v3 — deb 源码

## 结构
- `Prefs/`：系统设置里的“老贝贝连点器”偏好 bundle 源码（Theos）
  - `src/LBBRootListController.m`：读取已安装 App 列表、开关保存、动态改写注入筛选 plist
  - `Resources/Info.plist`：NSPrincipalClass = LBBRootListController
  - `layout/Library/PreferenceLoader/Preferences/LaoBeiBeiClicker.plist`：设置入口
- `tweak/LaoBeiBeiClicker.dylib`：原上传的“老贝贝连点器5.0.2_豆包修改版v3.dylib”（已 adhoc 签名）
- `packaging/`：deb 打包目录模板
  - `usr/lib/TweakInject/LaoBeiBeiClicker.plist`：注入筛选文件（权限 666，设置页开关直接改写 `Filter.Bundles`）
  - `Library/PreferenceBundles/LaoBeiBeiClickerPrefs.bundle`：设置 bundle 产物放这里
  - `Library/PreferenceLoader/Preferences/LaoBeiBeiClicker.plist`：设置入口 plist

## 设置页行为
- 通过 LSApplicationWorkspace `allInstalledApplications` 获取已安装 App（过滤 `com.apple.*`）
- 开关切换后保存到 `NSUserDefaults suite com.laobeibei.clicker` 的 `SelectedApps`
- 同时把选中 bundle id 写入 `<jbroot>/usr/lib/TweakInject/LaoBeiBeiClicker.plist` 的 `Filter.Bundles`
- 未选 App 不注入；切换后需彻底划掉目标 App 重新打开

## 编译
```bash
export THEOS=/home/user/theos
export PATH=/home/user/toolchain/swift-5.10.1-RELEASE-ubuntu22.04/usr/bin:$PATH
export LD_LIBRARY_PATH=/home/user/toolchain/llvm18/shim:$LD_LIBRARY_PATH
export TARGET=iphone:clang:16.5:14.0
export SDKROOT=/home/user/theos/sdks/iPhoneOS16.5.sdk

cd Prefs
# arm64 切片：lld
make clean
make ARCHS=arm64 LDFLAGS='-fuse-ld=/home/user/toolchain/llvm18/bin/ld64.lld -Wl,-platform_version,ios,14.0,16.5'
cp .theos/obj/debug/arm64/LaoBeiBeiClickerPrefs.bundle/LaoBeiBeiClickerPrefs /tmp/LBBPrefs_arm64.dylib
# arm64e 切片：cctools ld64
rm -rf .theos/obj/debug/arm64e
make ARCHS=arm64e LDFLAGS='-fuse-ld=/home/user/toolchain/cctools-port/cctools/ld64/src/ld/ld'
cp .theos/obj/debug/arm64e/LaoBeiBeiClickerPrefs.bundle/LaoBeiBeiClickerPrefs /tmp/LBBPrefs_arm64e.dylib
# 合并 fat 并签名
lipo -create /tmp/LBBPrefs_arm64.dylib /tmp/LBBPrefs_arm64e.dylib -output /tmp/LBBPrefs_fat
ldid -S -Cadhoc /tmp/LBBPrefs_fat
```
把 `/tmp/LBBPrefs_fat` 放入 `packaging/Library/PreferenceBundles/LaoBeiBeiClickerPrefs.bundle/LaoBeiBeiClickerPrefs`，将整个 `packaging/` 用 `dpkg-deb --build --root-owner-group` 打包即可。

## 已确认信息
- Preferences 进程是 `ARM-64`（不是 arm64e）
- 第一次崩溃发生在加载设置 bundle 的 `readClass`（arm64 切片由 cctools ld64 链接导致）
- 5.0.2-1 已改用 lld 重编 arm64 切片，但用户仍反馈闪退，需要新的 `Preferences-*.ips` 才能继续定位

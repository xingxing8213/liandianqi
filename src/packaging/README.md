# 老贝贝连点器 5.0.2（豆包修改版 v3）

## 使用
1. 安装后打开系统设置 → 老贝贝连点器。
2. 在“已安装的 APP”列表里打开需要注入的 App 开关。
3. 彻底划掉目标 App 后重新打开（首次开启或新增选择时建议重启桌面）。
4. 未勾选的 App 不会加载连点器 dylib。

## 说明
- 注入筛选文件：`/var/jb/usr/lib/TweakInject/LaoBeiBeiClicker.plist`
- 设置开关会直接改写该 plist 的 `Filter.Bundles`。
- 原 dylib 保持原功能，仅重新签名并打包。

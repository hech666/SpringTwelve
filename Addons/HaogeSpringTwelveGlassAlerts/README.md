# 5.2.0-89 固定默认玻璃弹窗（本地源码候选）

这是并入 89 主库的插件内源码 addon，不是额外 tweak、package、PreferenceLoader 页面或独立设置。默认直接启用固定值，不添加偏好键、通知、配置文件或 UI。

- 普通 UIAlertController / action sheet 覆盖、action handler 转发、文本框、键盘适配、长内容滚动和动画。
- 对原插件覆盖的 NiceCaller 双卡列表及两种精确系统远程授权提示保留支持门禁；远程布局仍用其原生独立参数。
- 普通弹窗默认卡片 328 pt 宽、圆角 34 pt、按钮高 50 pt / 间距 10 pt，超薄系统材质。共享默认表在 `Sources/HaogeSpringTwelveGlassAlertsShared.m`。
- SpringBoard only。启动入口只注册通知；离开注入器 constructor 栈并收到 application-ready 通知后，在主线程一次性安装 UIKit Hooks。远程系统弹窗逻辑只对其原恢复支持的 iOS 15–17 条件生效。
- 全部自定义类/方法/key/header/源文件使用 `HaogeSpringTwelveGlassAlerts` / `haoge_springtwelve_glassalerts` 插件命名空间。无原 GlassSuiteX dylib、授权代码或其它模块。

## 接线

现有 89 主 Makefile 显式包含此 addon manifest，并将 5 个 Objective-C 单元并入既有 `HaogeSpringTwelve` dylib。主启动源码在 SpringBoard 分支中调用 bootstrap。无新 Filter、package、target、subproject、PreferenceLoader 或配置变更。

这是对 89 源树的本地独立候选：仅两份原文件（主 Makefile、`HaogeSpringTwelveMain.xm`）接线，其余 89 文件与已交付源码逐项字节相同。见候选根目录的 `CHECKPOINT.md` 和 `evidence/glassalerts-local-validation.json`。

## 验证边界

在已配置的 SDK 环境下，5 个新增 `.m` 以现代 arm64e、ARC/exceptions、`-Wall -Wextra -Werror` 编译，诊断为零；五对象做过 relocatable link，插件自身符号已解析。ld64 的现存框架搜索项仅有 `-F/System/Library/Frameworks/` not found 警告。

没有运行完整 Theos/RootHide/Rootless build，没有生成或验收 deb，没有云 dispatch、提交/push、安装、注销或真机 UI 验证。源码是从指定上传包语义重建而来，并非作者原源码；对象编译与局部链接不能证明 UIKit 动态行为或视觉像素级相同。初次启用可能改变部分系统弹窗的交互呈现；若与原插件并启，重复 UIKit Hooks 可能冲突。

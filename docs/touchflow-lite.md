# 右侧上滑精简手势：固定默认版

以已交付设置合集 88 为源码基线，commit `527bfb1be93750eea943201f313ad17f97c37391`。保留微信直连、微信命名、去录音悬浮窗及电话/CallKit、PCM/helper/MP3 后端，不改变其它设置合集功能。

## 唯一可调项

首页恢复原四个分类；“杂七杂八”中仅新增“启用右侧上滑手势”总开关，位于原电池设备信息组之前。不再提供独立手势分类、详情页或新增分组。未保存时默认 OFF；已有合法 NSNumber enabled 值继续沿用。配置域仍为 `com.haoge.springtwelve.touchflow`，不改包身份、路径、RootHide 规则或独立微信子项目。

其它参数固定，不提供绑定、动作选择、面板编辑、震动、锁屏或距离/宽度调节：

- 第一档底部右侧上滑：系统截图，距离 110pt。
- 第二档右侧上滑：固定八项快捷面板，距离 200pt。
- 面板顺序：注销 SpringBoard、截图、开始/停止录屏、Kayoko 剪切板、微信付款码、支付宝付款码、微信扫一扫、支付宝扫一扫。
- 震动中、锁屏禁止执行、右侧区域宽度 15%。
- 面板沿用 88：高度 220pt、圆角 40pt、4 列两行；其余外观不变。

旧配置中的 bindings、allowLocked、hapticLevelV2、bottomDistance、bottomFarDistance、sidePercent 等值不再参与运行时快照，即使旧值已保存也采用以上固定值。不会主动删除、覆盖或迁移旧配置；仅偏好页可写 enabled，保持原子写、完整域镜像、专属 Darwin 通知与写入失败提示。注入端仍为只读。

删去本模块全部独立设置控制器、绑定页、面板动作编辑/排序页、动作选择页源码及其编译清单。偏好 bundle 的 addon 清单仅保留存储单元，不再重复编译动作目录/面板模型。杂七杂八控制器精确按独立域+enabled 路由到该存储，其余原偏好仍走原读写与通知路径。

## 启动与执行边界

87 的启动门禁和按需震动对象保持不变：主 ctor 仅在 SpringBoard 调用 bootstrap，收到 readiness 后异步至主队列，且总开关 ON 才创建管理器、安装 Hook、开始观察窗口。初始 OFF 不消耗 runtimeOnce。Hook 回调只查询已存在单例，OFF 不扫描窗口，保留 end/cancel 清理。没有 readiness 的晚注入继续 fail-closed，等待下一次 didBecomeActive。

仍只在解锁竖屏处理两档，松手执行当前档位，回退至第一档则截图；左侧与底部中间留给系统。锁屏现在固定禁用。付款/扫码依赖应用认证；Kayoko 需另行安装启用。不要同时启用抢占相同区域的手势插件。

## 验证边界

保留原录音回归、真实 Bootstrap/Foundation 12 个隔离启动场景与 RootHide 完整构建验包；新增实际 Shared.h、PanelModel.m、ActionCatalog.m 的 Foundation 配置测试，覆盖旧自定义/异常值不影响固定参数、总开关类型/默认、八动作顺序与面板 220/40。Linux 只做静态及严格 arm64e 对象检查，不冒充 native 执行；macOS CI 才执行 Foundation 测试。

构建状态与成品哈希见交付检查点；源码、对象或 CI 通过不等于真机启动、UIKit/私有手势 API 或外观效果已验收。

来源：<https://github.com/hech666/TouchFlow>，固定 `679a61b0f4ff7874757f808af1a47c7fe42db8b0`；保留作者归属与原接口参考。该上游快照未发现 LICENSE，不据此主张特定开源许可。

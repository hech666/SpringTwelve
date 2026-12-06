# 85 基线 + 右侧上滑精简手势（启动时序修订）

本分支以已交付的设置合集 85 为唯一源码基线：commit `dc3f15912ad8cf705b8defea922710aacda7f938`，tree `49b696e36385c092ef8edcb98a8415167c6cc238`。原 179 文件已与 85 源码 ZIP 及远端 Git 树核对。仅 6 个宿主/CI/偏好接线文件改变；其余 173 个原文件保持字节相同，包括微信直连探针、微信命名、去录音悬浮窗、电话/CallKit 与 PCM/helper/MP3 后端。

用户反馈 86 安装后 SpringBoard 黑屏，已提供的 IPS 与交付 86 主 dylib UUID 对应。该次异常链是 dyld initializer 中创建手势单例及震动对象，过早进入 UIScreen 主屏幕断言；不是对所有黑屏根因的概括。用户随后改为融合 85，并明确直接云编译。此分支不是原 85 包，也不是原 86 包，版本使用新的 CI 构建号，不覆盖旧交付或 main。

## 接入与启动边界

- 首页第五项“右侧上滑手势”，detail 为 `HaogeSpringTwelveTouchFlowRootListController`，并入原偏好 bundle；无独立 PreferenceLoader 入口或手势安装包。
- `Addons/HaogeSpringTwelveTouchFlow/` 含 28 个 .h/.m 和 1 个 addon .mk；主库与偏好分别使用显式清单。原架构、包身份、RootHide 规则和微信独立子项目保留。
- 主 ctor 仅在 SpringBoard 调用 bootstrap。bootstrap 仅注册 Foundation 通知及派发只读配置，不同步构造 UIKit 对象。收到 didFinishLaunching/didBecomeActive 后异步到主队列，且开关 ON，才依次创建管理器、安装 Hook、开始观察窗口；初始 OFF 不消耗 runtimeOnce。
- Gestures.init 不创建震动对象；震动只在有效手势触发且配置快照一致时按需构造。延迟强反馈会重新检查开关/快照，但不保证纯取消而配置不变时的第二脉冲也被消除。
- Hook 回调只查询已存在的 Gestures/Panel，不递归创建单例；热 OFF 禁用识别器而不清除已接管 session，继续消费对应 end/cancel。OFF 刷新不扫描窗口；不主动创建私有系统手势管理器。
- 无启动 ready 事件的 late 注入保持关闭，等待下一次 didBecomeActive，不绕过启动门禁。

## 功能范围

只保留底部右侧上滑及第二档。动作仅注销 SpringBoard、截图、开始/停止录屏、Kayoko 剪切板、微信付款码、支付宝付款码、微信扫一扫、支付宝扫一扫。保留面板增删排序/直接动作与面板模式、震动四档、允许锁屏、近远距离和右侧宽度；不增加其它手势或动作后端。

默认总开关 OFF、第一档截图、第二档八项面板、近 110pt、远 200pt、右侧 15%、震动中、锁屏执行 OFF。配置域 `com.haoge.springtwelve.touchflow`，不覆盖原 TouchFlow 或宿主设置；仅偏好页写配置。解锁竖屏两档、锁屏仅第一档直接动作的原限制保留；近远均 200pt 时第二档优先，不自动加 1pt。

## 验证边界

保留 85 全部原 CI，新增手势源码合同与同源 Bootstrap/Foundation host 测试。host 单独编译真实 Bootstrap.m，用 Config/Gestures 等替身检查启动通知、ON/OFF、主队列异步和 once 顺序；不执行 UIKit、Substrate 或私有手势 API。Linux 只能静态检查并明确跳过 native host；macOS CI 才实际运行隔离场景。

本说明不代表云构建成功或设备验收；构建状态、产物哈希另见交付检查点。私有 ABI、窗口场景、锁屏/解锁及 saved-ON 冷启动均仍需真机测试。Kayoko 需另装并启用；付款/扫码依赖应用版本与认证。

来源：<https://github.com/hech666/TouchFlow>，固定 `679a61b0f4ff7874757f808af1a47c7fe42db8b0`；保留作者归属与原接口参考。该上游快照未发现 LICENSE，不据此主张特定开源许可。

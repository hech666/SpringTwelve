# AppCleaner addon 交付记录

## 接线接口

- 目录：`Addons/HaogeSpringTwelveAppCleaner/`；不包含独立 target、包、过滤 plist、构造器或设置面板。
- `Addon.mk` 提供 `HaogeSpringTwelveAppCleaner_RUNTIME_FILES`（Runtime、LockStore、UI、Safety 四个 `.m`）及 `HaogeSpringTwelveAppCleaner_INCLUDE_FLAGS`（Headers、Sources）。
- 公开入口：`Headers/HaogeSpringTwelveAppCleanerAddon.h` 中的 `void haoge_springtwelve_appcleaner_bootstrap(void)`，由宿主显式调用。
- 宿主提供 ARC、ARC exception cleanup、Foundation/UIKit/QuartzCore、substrate 及宿主 Sources 的 include 路径。addon 不改动宿主 Makefile、启动入口、面板或配置实现。

## 行为与安全边界

- 仅 bundle 为 `com.apple.springboard` 且 process 为 `SpringBoard` 才启动。bootstrap 仅注册 Foundation 观察并异步请求主线程处理；收到 DidFinishLaunching 或 DidBecomeActive 之前不安装 hook、不创建 UI。
- 开关只调用宿主 Config 快照接口读取 `appSwitcherCleanerEnabled`，缺省 NO；先检查 NSNumber，再取 boolValue。字符串、缺失和其他类型均关闭。
- 观察宿主本地 `com.haoge.springtwelve.preferences-changed` 的通知名，以及启动/激活通知；每次通知立即原子递增动作世代，然后异步主线程刷新，快速 OFF/ON 也不能复用旧清理动作。
- hook 覆盖容器 layoutSubviews/setAppLayout: 和控制器 viewDidLayoutSubviews/viewWillAppear:/viewDidAppear:/viewWillDisappear:，共六处。运行时验证目标 UI 继承关系、方法返回类型、参数编码及数量；保留 substrate orig 链，每处 orig 恰调用一次。不开关系统手势代理，不给系统类新增方法。初次 appearance 未知时保守关闭，willAppear/willDisappear 锁存中途状态，只有真实 didAppear 才解除；首次开启时若切换器已显示，需要退出后重新进入一次。
- OFF 时不执行新清理或创建卡片 UI；已安装生命周期 hook 仍只维护本模块的保守锁存并透传原方法。弱集合跟踪的已有卡片手势禁用，图标隐藏不交互；按钮隐藏、禁用、停止粒子并取消令牌。ON 后对象需同时满足出现状态与交互安全门才刷新。不枚举全局 windows，不读取 UIScreen。
- 卡片下拉需向下、垂直方向占优且超过 45 点；只在正常结束且仍满足阈值时提交，cancel/failed 不提交。复核开始与结束的完整 bundle 集一致，避免卡片复用误锁。多项组中未全锁则整体锁定，已全锁则整体解锁，整组一次原子提交；任一锁定即显示锁图标。
- 垃圾桶 44 点按钮保留按压缩放、触发粒子和轻触反馈。150ms 延迟动作使用 weak/strong 生命周期、独立令牌、原子世代和所属视图/窗口复核；OFF、失去可见卡片、离开切换器或更换控制器 view 会取消。
- 清理先复制 appLayouts，再复制每个 allItems；接受 NSArray/NSSet/NSOrderedSet，类型不符、空集合、异常、超过 4096 项均保守跳过。每一个 item 都必须具有编码正确的 bundleIdentifier 方法并返回合法非空 NSString；任一未知、任一锁定或包含 SpringBoard 都跳过整个 layout。
- 获取容器后再次核对容器类型、appLayout 对象身份、全部 bundle 集和锁状态，去重容器并复核开关/动作世代；唯一清理出口是经过签名验证的 typed objc_msgSend `killContainer:forReason:`，reason 为 NSInteger 1。无进程猜测和额外退出主屏幕模拟；清理后不强制 dismissal。
- 独立状态文件为宿主 preferencesPath 所在目录下的 `com.haoge.springtwelve.appcleaner-state.plist`，继承宿主 RootHide 路径策略，不读写宿主配置/默认值。schema 为 version=1、lockedBundleIdentifiers 字符串数组。任一非法元素、根类型错误或读取错误都令整文件 unhealthy，保留原文件并禁用 clean/toggle；不静默过滤并覆盖。只有明确不存在的文件按初始空集处理。使用 NSDataWritingAtomic，写成功后才提交内存；失败保留旧锁并记录日志，不伪装已保存。

## 生产策略头

`Sources/HaogeSpringTwelveAppCleanerPolicy.h` 无 Foundation/UIKit，可由 Linux 原生 fixture 直接包含。生产代码实际使用以下函数：

- `haoge_springtwelve_appcleaner_policyEnabled(number, value)`
- `haoge_springtwelve_appcleaner_policyCanActivate(launchReady, enabled, processMatches)`
- `haoge_springtwelve_appcleaner_policyDirection(x, y)`
- `haoge_springtwelve_appcleaner_policyPull(x, y)`
- `haoge_springtwelve_appcleaner_policyShouldToggle(armed, ended, cancelled, x, y)`
- `haoge_springtwelve_appcleaner_policyMayClean(count, known, locked, springboard)`
- `haoge_springtwelve_appcleaner_policyIdentifier(stringType, text, length)`
- `haoge_springtwelve_appcleaner_policyStateHealthy(header, count, valid)`
- `haoge_springtwelve_appcleaner_policySameGeneration(began, current)`
- `haoge_springtwelve_appcleaner_policyInteraction(...)`
- `haoge_springtwelve_appcleaner_policyLifecycle(exiting, willAppear, willDisappear, didAppear)`

另由 `Epoch.h` 提供生产使用的64位原子世代读/失效操作。

## 实际本地验证

便携式入口为 `python3 scripts/verify-appcleaner.py`；候选外复编工具为 `tools/appcleaner-compile.py`、`tools/appcleaner-audit.py`、`tools/parent-final.py`，记录位于同项目 `evidence/`。

- 最新四个生产 `.m` 分别在 `-Os`、`-Oz` 下真实生成八个现代 arm64e relocatable 对象。编译器 clang21.1.2，目标 arm64e-apple-ios15.0，SDKSettings 实际16.4。ARC/ARC exceptions/ObjC exceptions/blocks/Wall/Wextra/Werror 等严格选项全部保留，exit0、无诊断，CPU subtype 0x80000002。没有完整主 dylib 链接。
- 父级另重新编译宿主 main Logos 与原 Misc controller 两个严格 arm64e 对象，无诊断。
- 正式源码测试两档均通过：基础 Policy **252** 断言；安全回归 **1376** 断言及 **40000** 次并发失效。候选外附属工具另各通过基础 **161** 与对抗 **350** 断言。各套有重复覆盖，不累加冒充互异场景或真机测试。
- 新增模块及八对象的命名/加载节审计通过；原生产录音、TouchFlow、电池等文件字节保留。旧静态检查14项、原生C测试5组×两档通过。`verify-battery-info.py` 在原89与候选均第65行失败，为旧校验失配，单独记录而不修改旧模块修绿。
- 本机原音频fixture在候选和完全相同的原89源码下均触发系统 libmp3lame 的 quantize.c 断言；此次本地音频回归为 **BLOCKED**，没有完整解码 PASS。此处不推断根因，也不改变原音频源码。
- 独立复审已在当前生产源码快照关闭 B1（同步世代）、B2（共用交互门/生命周期锁存）、B3（坏状态整文件拒绝）。生产摘要须与 `review/recheck-b1-b3.md` 和父最终报告一致；随后仅文档/归档更新不改变这组生产哈希。

## 尚未验证

没有链接完整主 dylib、打包、安装、云构建、联网或提交。未在 iOS/SpringBoard 执行 hooks、私有 API、UI/粒子/触感、通知投递、真实文件错误注入或重启持久化。C策略/原子primitive和确定性调度模型不等于 NSNotification/GCD/UIKit 运行证明。

RootHide 路径通过既有宿主路径函数继承，但本机缺少真实 roothide.h；对象验证采用 rootless 头路径，不能称完整 RootHide 编译通过。私有 API 或安全状态不匹配会保守拒绝动作，严格检查可能影响一键清理完成率、下拉成功率与布局扫描开销，均需真机后续验证。坏状态文件需用户自行修复或移走，再重启 SpringBoard 重新加载。

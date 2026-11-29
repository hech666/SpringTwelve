# 禁用横条左右滑动切换 App

## 48版：识别前拒绝横滑

用户提供的视频显示，旧终点拦截会让 App 卡片先跟手横移，再回弹。48版新增 `SBHomeGesturePanGestureRecognizer -_shouldBegin` 前置判定：原方法仍先调用一次；原本不允许开始时保持不允许；原本允许且旧开关开启时，使用该识别器 view 坐标下的 translation，零位移时回退 velocity，仅在水平方向绝对值严格大于垂直方向时返回 NO。手势不先开始再被取消，目标是让纯横滑不产生卡片拖动/回弹，而非全局关闭动画。

垂直优先、等幅对角线、零运动及异常非有限坐标均不被新策略额外拒绝。上滑回桌面/进后台仍走系统路径；应用自身的横向列表不经过本 Hook。若手势先以上滑开始、之后才转横向，不能静态保证没有已开始的动画。保留原终点 1/2→0 逻辑作补充保护。

新 Hook 仅在 SpringBoard、类是 UIPanGestureRecognizer 子类且 `_shouldBegin` 的无显式参数 BOOL ABI 符合时注册；与旧终点 Hook 分别校验。公开运行时头文件只证明选择器/继承存在，不证明真机调用顺序或视觉效果：
- [iOS16.3 运行时声明](https://developer.limneos.net/?ios=16.3&framework=SpringBoard&header=SBHomeGesturePanGestureRecognizer.h)
- [固定iOS17识别器头](https://github.com/MTACS/iOS-17-Runtime-Headers/blob/d1d960dfaa4107765dd7fcf891e4967c0930d5fd/PrivateFrameworks/SpringBoard.framework/SBHomeGesturePanGestureRecognizer.h)
- [固定iOS17父类头](https://github.com/MTACS/iOS-17-Runtime-Headers/blob/d1d960dfaa4107765dd7fcf891e4967c0930d5fd/PrivateFrameworks/SpringBoard.framework/SBScreenEdgePanGestureRecognizer.h)

48版验证：实际共享方向策略有20000组有限值用例及垂直/对角/零/非有限边界；另有源码范围校验、Logos/arm64e编译和云端整包检查。均不替代 UIKit 手势/设备动画实测。安装后须注销 SpringBoard 加载新 Hook；原开关值保持，不新增开关或持久化值。

## 设置与边界

- 位置：SpringTwelve → 禁用和隐藏 → **禁用横条左右滑动切换 App**。
- 独立键：`disableBottomHomeBarSwipe`，域 `com.haoge.springtwelve`，默认 **OFF**。
- 与 `hideHomeBar`（隐藏 Home Bar）完全独立：隐藏横条不会自动禁用手势，禁用本手势不会自动隐藏横条。
- 不新增配置读取器、持久化默认值或通知观察者；只读现有 `HaogeSpringTwelveOn` 配置快照，沿用已有设置更新机制。

## Hook 语义

实现位于 `Hooks/HaogeSpringTwelveHomeBarSwipe.xm`，依据用户提供的 `DisableBottomHomeBarSwipe.xm`。仅迁移目标 Hook 的行为，不迁移附件中的旧配置域和加载适配器。

目标为 `SBHomeGestureFinalDestinationSwitcherModifier` 的实例方法 `-currentFinalDestination`。每次调用首先以 `NSInteger` 接收一次且仅一次 `%orig`，然后读取快照：

| 开关 | 原始返回值 | 最终返回值 |
| --- | --- | --- |
| OFF | 任意有符号 64 位值 | 原值 |
| ON | `1` 或 `2` | `0` |
| ON | 其他任意有符号 64 位值 | 原值 |

不先缩窄为 `int`、`BOOL` 或无符号值；例如 `0x100000001`、`0x100000002` 不得被误当成 `1`、`2`。目标方法原有副作用无论开关状态均会执行。

构造器仅允许 bundle ID 为 `com.apple.springboard` 且进程名为 `SpringBoard` 的宿主。注册前验证：

1. 目标类存在。
2. `NSInteger` 与指针均为 64 位。
3. 实例方法存在，运行时参数数目为 `2`（仅 `self`、`_cmd`，无显式参数）。
4. 返回编码严格为有符号整数 `q` 或 `l`，对应本机 `long long` 或 `long` 的宽度必须为 8 字节。
5. 隐式参数编码分别为 `@` 和 `:`。

校验失败只跳过相应 Hook，不尝试猜测其他选择器。注册**不依赖开关当前值**，因此启动时 OFF 不会阻止后续在已有配置刷新机制下开启；无需为切换此开关额外重装 Hook。

`Makefile` 使用 wildcard 纳入本文件；48版单注入库结构保持不变。现有四分类为 Phone/DisableHide/General/Misc **9/14/7/3**，共 **33** 个唯一键。

## 历史端口验证（不是48版设备实测）

- 独立模型从新文件提取实际 ABI guard 和方法体，以宿主 C++ stub 编译执行，并以附件方法体及独立期望值交叉核对。
- ABI 矩阵 **1082** 例：缺失类/方法、正确 `q/l`、错误返回类型、0–5 个参数、错误隐式参数编码。
- 行为矩阵 **20056** 例：开关 OFF/ON、正负 64 位边界、32 位边界、低位为 `1/2` 的大整数、10000 个固定种子的随机 64 位值；验证 `%orig` 恰好一次且先于快照读取、运行时切换后按新快照判断、与附件语义一致。
- Logos 预处理通过；使用真实 iPhoneOS 16.5 SDK、Apple Substrate framework 头文件，以 ARC、blocks、`-Wall -Wextra -Werror` 对 `arm64e-apple-ios15.0` 和 `arm64-apple-ios15.0` 作语法检查通过。
- `python3 scripts/verify-preferences.py` 通过：3 个真实导航链接，5/13/7 个开关，25 个键唯一，cell/default/domain/notification 与契约相符，plist 可解析。
- 仅对本功能涉及文件执行 `git diff --check -- <paths>`，通过。

上述模型/语法检查不等同于真机验证、完整链接或打包验证。未安装插件、未注销设备。私有类或方法 ABI 变化时本功能按设计跳过，不承诺所有 iOS 版本具有相同手势终点枚举。

## 真机验收清单

1. 首次无配置安装：新开关为 OFF，底部左右切换 App 保持系统行为。
2. OFF → ON：配置快照刷新后，底部横条左右切换不再切换 App；ON → OFF 后恢复。
3. 分别组合 `hideHomeBar` 的 OFF/ON，确认两个开关互不联动。
4. 核查上滑回桌面、进入 App 切换器及其他手势的结果；本模块只更改目标方法返回 `1/2` 的路径，不能仅凭静态模型认定真机全部手势已验收。
5. 在非 SpringBoard 宿主（如 MobilePhone）确认不注册本 Hook；缺失目标类或 ABI 不符的系统应安全跳过。

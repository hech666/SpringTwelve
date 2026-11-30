# 设置提示守卫（SpringTwelve 合集适配）

## 宿主接线

新增 `Sources/HaogeSpringTwelveSettingsGuards.m/.h`；宿主自己的 constructor 导入头并调用
`haoge_springtwelve_settingsguard_start()`。头内含 `extern "C"`，可以从 Logos/Objective-C++ 调用。
本模块不提供 constructor，不改注入 plist、面板、Config、Makefile 或 CI。

| 宿主面板名称 | 已缓存配置键 | 缺省 |
| --- | --- | --- |
| 屏蔽部件与维修记录 | `suppressBatteryServiceWarnings` | OFF |
| 屏蔽系统更新提示 | `suppressSoftwareUpdatePrompt` | OFF |

只使用现有 `HaogeSpringTwelveOn(key)`，不新建偏好域、写入默认值或引入 AS flags。
只在 `NSProcessInfo.processInfo.processName == Preferences` **且**
`NSBundle.mainBundle.bundleIdentifier == com.apple.Preferences` 时注册通知、初始化 Config、安装钩子。
两个身份来自不同目标对象；其他 UIKit 进程不会因导入本源文件而启用。

## 源码与行为

实际读取并适配了 SettingsShelf 原 `HaogeSettingsShelfGuards.m`、原 Runtime 的根列表流程，
并核对提取的 `SettingsShelfCore.m`。保留原属性键、维修词表、容器递归深度限制、
URL/Class/AttributedString 匹配、FollowUp accessor 匹配、组头删除规则。
更新标题后备条件保持 `iOS AND (可用 OR available)`，不是三个词的 OR。
`com.haoge.settingsshelf.category.*` 仅作为兼容豁免，不生成任何导航。

独立开关：维修 OFF 时所有维修替换调用原实现；更新 ON 不会开启维修替换。
非匹配 FollowUp 在 ON 时也必须进入原 `addItem:`；两项均 OFF 的纯过滤返回原对象。
纯过滤入口为 `haoge_springtwelve_settingsguard_filterRows(rows, repair, update)`：
nil 原样返回，无命中保持 identity，不修改输入；混合组保留头尾，整组命中才删组头，原本空组保留。

维修 hooks：BatteryUIResourceClass 的 `genuineBatteryStatus`、`getBatteryHealthServiceState`、
无参数 `getBatteryServiceSuggestion` 和有参数 `getBatteryServiceSuggestion:`；
SystemHealthUI 的 `getCurrentSystemHealthInfoSpecifiers`、`isVaildCAA:`、`isValidCAA:`；
FLGroupViewModelImpl 的 `addItem:`。无参数与有参数 suggestion 使用不同 C 签名。
整数返回分支完整保留 `c C s S i I l L q Q B`；拒绝参数数目、参数类型、返回类型不符的方法。
注册按真实 Class/metaclass + selector 幂等；原实现按相同键查找，避免不同类同 selector 串用。

## 完整根列表接入与恢复

按 `PSUIPrefsListController` → `PrefsListController` → `PSGGeneralController` 优先顺序，
选择第一个已加载且 getter/reload ABI 兼容的类，选定后不同时改动其他根类。
安装 `specifiers`、`reloadSpecifiers`、可用的公开/私有连续插入入口、
`insertMovedThirdPartySpecifiersAnimated:`、`refresh3rdPartyBundles`、
`viewWillAppear:` 和 `viewDidAppear:`；各入口先核验完整显式参数 ABI。
没有 Grouping、Inventory、导航数量前置条件。

冷态 getter：只在 `isViewLoaded == NO` 时修改可变缓存；不可变缓存仅通过已验证的
`setSpecifiers:` 保持宿主缓存与返回值一致。无法安全同步缓存时保持原返回值并安排协调。
活表 getter：不 setSpecifiers、不 reloadData、不直接写 backing array。
下一主队列按原对象 identity 求删除索引，合并命中连续段，从后向前调用经 ABI 核验的
`removeContiguousSpecifiers:animated:`。不存在或 ABI 不兼容则不冒险操作活表。

本地 `HaogeSpringTwelvePreferencesChanged` 在 Config 新快照后发出；通知读取缓存开关，
变化时为所有已见根实例标记待 reload，并合并到下一主队列。
先通过系统 `reloadSpecifiers` 丢弃旧过滤缓存、重建原始数据，再做必要过滤；
**不是**把旧过滤数组再次过滤当作 OFF 恢复。
用 busy/reconciling 防重入；系统转场 coordinator 或表 hasUncommittedUpdates 仍活动时，
保持单个待处理项并延后 50ms 重试，避免异步 reload 插入当前 UI 事务。

启动前先注册本地 observer，再初始化/读取宿主 Config，下一主队列再次读取，闭合窗口。
Config 自身已有初读与 Darwin observer 之间的补读。NSBundleDidLoad、应用激活及启动前 8 秒
每 0.5 秒会重试维修与根类安装；dispatch_once 仅控制状态/observer，不包住缺类查找。
缺类不会被永久记为已安装。

## 测试与实测范围

`tests/haoge-settings-guards-tests.m` 直接导入真实 production `.m`，自行定义
`HAOGE_SETTINGSGUARD_TESTING`；该开关只排除 UIKit 宿主入口，用 Foundation mock 提供缓存 flags
与 MSHookMessageEx，不另写一份 matcher/filter。

macOS CI 命令（无需额外 source、header 路径或 flags）：

```sh
xcrun clang -fobjc-arc -fblocks -fobjc-exceptions -Wall -Wextra -Werror \
  -framework Foundation tests/haoge-settings-guards-tests.m \
  -o /tmp/SpringTwelveSettingsGuardTests
/tmp/SpringTwelveSettingsGuardTests
```

覆盖：独立 flags、nil/无变化 identity、混合组/整组/空组、更新标题 AND、中英文与嵌套 URL；
OFF 原实现、两个 suggestion ABI、非匹配 FollowUp、错误 ABI 拒绝、100 次切换幂等；
十一种整数 ABI 的真实替换/原实现分支；根类缺失后动态注册再安装；
冷态可变/不可变缓存一致、活表逆序连续段删除、插入后协调、系统 reload 恢复 OFF、转场延期。

本地只执行 iOS SDK 下的 production 与 host-test **编译**；本环境不是 macOS，
不能把交叉编译成功宣称为 Foundation 可执行测试通过，更未进行真机注入/UI 验收。
真实 arm64e production 对象输出在 `/var/minis/workspace/guard-integration/settingsguard.o`，
编译日志为同目录 `settingsguard.log`；测试交叉编译对象/日志为 `settingsguard-tests.o/.log`。
SDK 路径名为 iPhoneOS16.5.sdk，实际 SDK metadata 为 16.4。
使用 Theos vendor/include、`-F vendor/lib`、ARC/blocks/Objective-C exceptions、Wall/Wextra/Werror。

## 接入边界与风险

本模块只抑制 Settings 呈现，不修改硬件真实性、系统维修记录数据或系统更新机制。
名称/词表沿用原实现，并非所有地区/系统版本的设置界面都已实机确认。
私有 API 缺失、改名、ABI 不兼容或根类完全不同会 fail closed；首个根实例需在
getter/受钩生命周期出现后才能加入弱引用协调集合。
系统 reload 若被其他插件替换为不重建原始 specifiers，本模块无法保证 OFF 恢复。
面板键、Preferences 注入目标、编译源文件清单及宿主 constructor 由父工程统一接入。
不得把本地对象编译当作完整 dylib 链接、macOS 测试执行或设备 UI 成功。
没有执行云构建、推送、安装或重启；没有触碰旧录音文件。

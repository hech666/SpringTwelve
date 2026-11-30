# 屏蔽激活提示：合集内集成

## 来源与范围

完整读取上传的 `ActivationSuppressor-1.1.5-core-reconstruction.zip` 三个成员后适配：`ActivationSuppressor.m`、`ActivationSuppressor.plist`、`README.md`。上传材料本身说明是 1.1.5 的语义重构，不是供应商原始源码。

- ZIP SHA-256：`e95bd33b871aab70ac20a97201f209d5c0475d2b23534de772dfc617c291c35a`。
- ZIP 内源码：12,260 字节，SHA-256 `306c4bb242338328ed127419c10908378df54466c985aa5afd63998c48fd4bdd`。
- 本模块只处理已有 Setup UI 决策与 SpringBoard 提示的正常 Close 动作；没有设备激活绕过、激活状态修改、账号/许可修改。

本线程仅新增：

1. `Sources/HaogeSpringTwelveActivation.h`
2. `Sources/HaogeSpringTwelveActivation.m`
3. `tests/haoge-activation-policy.m`
4. `docs/activation-suppression.md`

不修改现有文件，不新增工程、独立 dylib、constructor、偏好面板、偏好域、偏好文件或文件日志。现有 `Sources/*.m` 收集本实现；统一 constructor、进程过滤器、面板、契约和 CI 由父线程接入。

## 入口和配置

统一 constructor 导入头文件并调用：

```objc
haoge_springtwelve_activation_start();
```

头文件显式提供 `__cplusplus` / `extern "C"` 包装，可从 Logos `.xm` 的 C++ 编译单元调用 `.m` 导出的 C 符号。本地 Objective-C++ 调用对象已经检查：未定义引用为 `_haoge_springtwelve_activation_start`，没有 C++ 名字修饰。

唯一键：`suppressActivationPrompt`。面板名称由父线程确定为“屏蔽激活提示”。只调用既有 `HaogeSpringTwelveOn` 读取快照，未写默认值；缺键依现有契约为 NO。

`start` 在创建 Config、注册观察器或排入主队列初始化前，用 `getprogname()` 精确比较 `Setup` / `SpringBoard`，其他进程直接返回。Config 初始化、通知观察与 hook 安装都在主队列。只消费 Config 已有的主队列本地偏好通知，不另注册 Darwin 观察器。

重复 `start` 不重复观察、不重复安装；已保存原 IMP 的方法不再安装。主队列收到 `NSBundleDidLoadNotification`、偏好变化或重复 `start` 时会重试缺失接口；整个安装检查不是一次性的 `dispatch_once`。OFF 时不新装 hook；已有 hook 的行为在事件发生时读取开关，ON 后只处理未来事件，不主动扫描/关闭已显示的提示。

## 保留的核心语义

### Setup

- 仅请求类身份精确等于 `BuddyUpdateFinishedController`，且开关 ON 时抑制；不匹配其他类或子类。
- 优先 `BFFFlowStarter` 实例方法 `controllerNeedsToRunForClass:`，要求返回 `B`、第三参数 `#`，参数总数 3，并核对 `self` / `_cmd` 编码；匹配目标时返回 NO。
- 首选接口缺失或 ABI 不兼容时，尝试 `BuddyNavigationFlowController` 的 `_createConditionalFlowItemForClass:`，要求返回 `@`、第三参数 `#`；匹配目标时返回 nil。
- 成功选择 fallback 后保持该路径，不因稍后首选类出现而额外叠加第二条 hook。
- OFF、请求非目标类及缺目标类时，使用保存的正确类型原实现，保留接收者、selector、请求 Class 和返回值。

### SpringBoard

- `UIAlertController` 的 `viewDidAppear:` 首先且只调用一次原实现；随后仅在 ON 时排入主队列检查，检查执行时及最终发送前再次读开关。
- 文案必须为标题或消息在去首尾空白/换行、转小写后的全串匹配：`需要激活`、`需要啟用`、`activation required`、`activation is required`，或者主 bundle 的 `SpringBoard` 表中 `ACTIVATION_REQUIRED` 的小写本地化值。没有子串、正则或宽泛“激活”匹配。
- 相比上传重构，仅对“本地化缺失直接返回 key”进一步收紧：裸 `activation_required` 不当作激活文案。
- 必须恰好一个动作，动作启用，标题转小写后精确等于 `关闭`、`關閉` 或 `close`；不把 OK、取消、完成或其他文本当作 Close，不额外 trim 动作标题。
- 使用 `viewIfLoaded.window` 要求已加载且当前附着窗口，不触发视图加载；要求 `isBeingDismissed == NO`，且没有本模块 pending 标记。
- `_dismissWithAction:` 必须存在；同时检查实际 runtime 方法编码和对象报告的签名，要求返回 `v`、第三参数 `@`、总参数 3，并验证接收者/selector 参数。签名解析失败时保留提示。
- 发送前设置本模块关联 pending，使用原来的唯一 `UIAlertAction` 调用 `_dismissWithAction:`；不直接调用 handler、不强制隐藏、不调用替代 dismiss API。
- `viewDidDisappear:` 先且只调用一次原实现，再清理本模块的 pending。即使开关在一次已发起的正常关闭期间变成 OFF，也只清理自身关联状态，不触发 UI 操作，以便同一 alert 将来复用。
- 其余提示均按原行为；关闭开关后不发起新的关闭，不撤销此前已正常发送的 Close 动作。

Hook 统一使用 `MSHookMessageEx`，不手写 `method_setImplementation`，不直接改父类方法。生命周期方法也有 ABI 检查；缺方法、缺类或不兼容时不安装对应路径。诊断仅必要时使用带模块名前缀的 `NSLog`，没有上传实现的两个文件日志路径。

## 可直接用于 CI 的主机测试

从仓库根目录运行，不需要 UIKit、Foundation、Objective-C runtime 或手写 stub；`.m` 在这里明确按 C 编译。测试文件自带条件 `main`：

```sh
cc -x c -std=c11 -Wall -Wextra -Werror \
  -DHAOGE_SPRINGTWELVE_ACTIVATION_TEST_MAIN=1 \
  tests/haoge-activation-policy.m -o /tmp/haoge-activation-policy-tests
/tmp/haoge-activation-policy-tests
```

本机以 `clang-19` 执行相同命令已得到：

```text
PASS 74 production activation helper checks (host policy mocks only)
```

测试直接调用生产头文件中的进程、ABI 编码、精确文案、Close、Setup 类身份及综合 dismissal 门禁 helper；不是另抄一套匹配策略。包括逐一破坏每个 gate、OFF 前后、pending、缺本地化、非目标进程和错误签名。只验证标准化后的 helper 输入；没有执行 Foundation 标准化、真正的 UIKit 生命周期/可见性、Substrate 原 IMP 链、通知/dispatch 或设备系统交互。

## 本地严格对象编译

```sh
SDK=/var/minis/shared/toolchains/sdks/iPhoneOS16.5.sdk
THEOS=/var/minis/shared/toolchains/theos
PROJECT=/var/minis/workspace/SpringTwelve
OUT=/var/minis/workspace/guard-integration
for ARCH in arm64 arm64e; do
  clang-19 -target "$ARCH-apple-ios15.0" -isysroot "$SDK" \
    -I"$THEOS/vendor/include" -F"$THEOS/vendor/lib" \
    -fobjc-arc -fblocks -Wall -Wextra -Werror \
    -c "$PROJECT/Sources/HaogeSpringTwelveActivation.m" \
    -o "$OUT/HaogeSpringTwelveActivation-$ARCH.o"
done
```

实际 clang 为 Alpine 19.1.4；SDK 目录虽名 16.5，`SDKSettings.plist` 实际 `Version=16.4` / `CanonicalName=iphoneos16.4`。两个 MH_OBJECT 各 26,560 字节；arm64 subtype `0x00000000`，arm64e subtype `0x00000002`，后者不是现代 PAC ABI 或可安装包验证。

完整命令和结果保留于 `/var/minis/workspace/guard-integration/activation-compile.log`；两个对象、主机测试程序、Objective-C++ linkage probe 对象及复现/检查脚本同目录。严格零 warning 仅指本模块两架构对象、主机测试和 C++ 调用探针这四次编译；没有放宽或禁用 warning，不代表合集、面板或其余模块均零 warning。

## 未验证与人工验收

没有链接合集 dylib、打包 deb、推送、云构建、安装、重启或真机运行。实际私有类/selector、Substrate/PAC 兼容、Setup 页面行为、正常 Close action 回调及 UI 可见性仍需目标系统验证。不是设备激活修复结论。

建议设备验收：默认 OFF 与动态 OFF 保持原提示；ON 只对上述精确文本和单一启用 Close 提示生效；多按钮、禁用 Close、非激活文本、不在窗口、正在 dismiss 均不关闭；排队后切 OFF 不关闭；重复事件 pending 不重复发送；消失后可复用；Setup 非目标 Class 与子类仍走原实现；缺类及偏好启用后的晚 bundle load 只重试尚未安装的目标接口。

# 原生电池信息岛：66 崩溃后的契约补齐候选

## 证据与边界

用户在 iOS 16.6.1 / 20G81 长按电池触发 SpringBoard 崩溃；日志与66主库UUID一致。最后异常栈经过 `SAUISystemApertureManager _reevaluatePromotedElements +400` 和数组插入。日志未给出异常 reason，无法确认具体 nil 对象、哪个 getter 或系统内部控制器构造失败；本文不把参考源码差异称为已证明根因。

参照用户已在同设备通过的 NotificationIsland8 固定提交 `ab30a68bc2d41664b053c55c8adcbf6c76a2f592`：
- `continuation-element-r3/source/DIMiniElement.m` 的三身份getter、独立身份和provider、当前/支持布局getter。
- `TOREElementLayout.m` 的非驻留模式3和保留super调用的模式切换。
- `TOREElementOrdinaryLeaves.m` / `continuation-element-r4/source/TOREElementRemaining.m` 的临时alert而非activity分类。
- `continuation-presentation-r3/source/TOREIslandManagerPresentation.m` 的assertion身份保护与本地失效清理。

这些只是参考子类显式实现的证据，并不证明系统基类缺失对应方法。

## 此候选的范围

- 动态查找系统父类，不静态链接私有类、不hook全局基类。
- 每次展示创建独立、不可变的身份，提供 client/element/unique 三个标识，不再复用UI owner指针作为展示身份。
- 明确当前/支持/偏好布局和临时alert分类；模式变更维护本地状态并保留经ABI校验的super行为。
- 独立内容provider持有本次view；旧元素不会回读UI owner里属于新展示的view，也不会因owner清理而读空。
- 构造/调用前检查关键selector的真实方法签名；注册前核对身份、布局、分类与必需内容。拒绝不完整契约，不伪造UIWindow回退、不吞全局异常。
- 主动失效时保持旧element/provider/view到同步调用结束；系统失效回调只清匹配的assertion，不再请求失效；保留一次结束通知。

偏好40项、默认OFF、采集helper和录音源码不变。

## 验证层次

同源Foundation测试直接编译生产 `HaogeSpringTwelveBatteryApertureElement.m`，用运行时原生父类替身检验关联状态、初始化时的身份/provider可见性、模式super调用、ABI不匹配拒绝、每次身份唯一和内容所有权。它不是C模型，也不是对真实SystemAperture后端的验证。CI需在 -Os/-Oz 两种优化下运行，失败不继续成包。

另外执行iOS SDK严格现代arm64e对象编译、现有电池生产头断言、偏好/显示/录音合同与产物签名/无PAX/隔离解包验收。全部成功也只能称候选通过这些层次，不能称原崩溃已真机修复。

目标设备仍须从单次解锁长按开始验证：是否呈现/滚动/刷新、按时消失、重复展示、系统/手势失效、锁屏结束及是否残留。失败先关闭功能，保留新ips与不含音频内容的诊断；不要反复触发。

# 90版后台清理无效：隔离局部修订

状态：LOCAL_PARTIAL_FIX_FOR_DEVICE_RETEST。基线90 d51eaf69751b8be398546a1f2147150ee7c32748。本文件不把该候选称为91、完整修复、可用成品或已真机验证。

## 设备反馈
用户2026-12-07 12:50报告开启后台一键清理没有用；截图显示该开关ON、切换器有重叠卡片，没有垃圾桶。截图不能证明真实容器枚举、hook命中、appearance序列或锁文件状态。

## 本地更改
1. ownerSafe仍先检查全局idle/窗口/转场，并保留任何超宽卡片拒绝；在正常overview卡片中改为至少一张独立满足原cardSafe的前景卡片即可。被遮挡邻卡不再一票否决。没有降低95%可见、hitTest或逐项kill前锁/身份校验。
2. 只由启用/真实didAppear事件触发最多4次补刷新（80/160/240/320ms逐次延迟，累计约800ms），同时刷新已跟踪卡片和controller。世代、live开关或token变化立即丢弃；补刷新本身不能解锁未知appearance，不从layout不断重排。
3. 固定枚举匿名计数和6个hook的orig非NULL布尔结果写入独立诊断plist；ON且ready后有事件才工作，最多每2秒一次，写盘在串行后台队列。没有应用标识、联系人、音频、截图、原始指针或异常内容。逻辑文件为/var/mobile/Library/Preferences/com.haoge.springtwelve.appcleaner-diagnostics.plist，实际用既有RootHide preferencesPath映射，不写主偏好/锁文件。

## 尚未修复或证明
- 90对viewDidAppear的硬依赖是否与设备私有展示序列相符，未知。没有通过layout伪造出现或删掉退场锁存；若设备未产生didAppear仍会拒绝，诊断可区分缺hook与未appearance。
- 系统scroll tracking/共同pan可能阻止自己的下拉开始或中途清空。此候选只增加计数，没有盲目豁免系统手势，也没有完成收集/提交两阶段改造。
- 全树安全检查以及一次kill引发动画可能影响多项完成率；不声称已完成实机清理。
- 诊断计数会累积多个检查位置，不能把数值解释为用户操作次数或某一条唯一路径。缺少诊断文件也可能是未ON/未ready/退出太快/写盘失败，不据此唯一定位。
- 原README中“退出再进入一次”的提示是设计假设，不是所有私有切换器都必触发didAppear的证明。

## 实际验证
四生产.m在Os/Oz严格现代arm64e对象编译：8对象无诊断，仍为本地rootless头路径而非完整RootHide链。原252+1376断言/40000并发原子失效两档通过；新增96条overlap/settle断言包含可复现旧90错误否决的模型。C模型不是UIKit命中/通知/手势/写盘运行测试。旧录音/微信/TouchFlow/电池/宿主/CI及锁Store均未改。

本修订尚未提交/上传/云dispatch/产新deb/安装/重启。若用户确认制作测试包，必须从该候选及evidence/local-report.json的SHA核对，新分支/新构建号，原90保留；成品明确是待设备复测的局部修订，不以云CI成功替代设备行为结论。

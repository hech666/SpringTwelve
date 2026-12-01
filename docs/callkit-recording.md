# 其他应用 CallKit 通话录音

设置入口位于「设置合集 → 电话设置」，开关 `haoge_springtwelve_voipRecordingEnabled` 独立保存且默认关闭。当前实现目标是 SpringBoard 中通过 CallKit 上报、进入 connected 状态的通话；不向每个第三方 App 注入，也不复用 MUtool 闭源程序。

录音复用设置合集已有两路系统 tap 与实时 MP3 helper；启动同步修复增加编码前的有界稳定预缓存（见 `recording-startup-sync.md`），采集接口、编码参数及完整解码发布策略不变。通话 UUID 只用于本地会话所有权，不写入文件名或诊断日志。多通话/蜂窝同时存在时采取保守互斥策略，避免错误停止其它会话；不是逐 App 音源隔离。

诊断版本会记录 CallKit 事件时的开关状态、蜂窝快照计数、helper 来源以及时间戳连续性拒绝的具体类别；不会记录 CallKit UUID、电话号码或联系人。错误码 31 仍然 fail-closed，不会为了产出文件而放宽同步校验。

**范围限制：**未使用 CallKit 或未报告 `hasConnected` 的 App/模式不会由此路径自动识别；显示一个 App 名称只代表 UI 标签，不能证明采集成功。固定系统 speaker/mic tap 可能受 iOS 音频路由、App 音频实现、私有 API 权限影响；尚不保证听筒、免提、蓝牙、有线耳机、保持/切换路由或双方音轨。用户应在录音前征得所有参与者同意。

本功能需在设备上验证；源码结构检查、状态策略测试、arm64e 编译/包校验都不能替代实际通话录音复测。

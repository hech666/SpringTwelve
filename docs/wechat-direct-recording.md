# 微信应用内通话录音：82基线独立实现

## 范围

以设置合集5.2.0-82、commit `214c7cd1061ab26e45e5784432883df69d670915` 为基线。保留现有电话和CallKit入口，新增仅注入 `com.tencent.xin` 的 `HaogeWeChatDirect` 子目标。原主注入过滤器、实时helper、PCM同步与MP3编码/校验代码、权限和录音列表均不改。默认仍使用原有OFF开关 `haoge_springtwelve_voipRecordingEnabled`，不新增常驻守护进程。

用户上传RainCall2.6-2-14仅作为只读行为参考：其微信模块观察AVAudioSession，Darwin通知给SpringBoard，独立helper用ATAudioTap/AudioQueue采两路再写CAF。本实现没有复用其二进制、代码包、通知命名、设置、AI/字幕、联系人同步、sudo回退或TCC数据库修改；继续使用设置合集既有的双路PCM→LAME→MP3后端。

## 事件流程

1. 微信进程安装AVAudioSession激活/类别/模式setter观察。所有方法原参数、原调用与返回值保持；只有成功原调用才更新状态。构造时独立记录加载，不因开关关闭或跨沙盒偏好不可读而静默退出。
2. 需要观察到成功激活、PlayAndRecord、VoiceChat或VideoChat、未中断，并连续稳定1秒。每2秒复核模式和SpringBoard授权，活动会话发送含PID、随机会话nonce与状态的Darwin提示，不传联系人、号码、呼叫UUID或音频。没有调用微信私有业务selector。
3. SpringBoard仍以自己的原偏好快照作最终授权。事件桥验证所声明PID的UID、实际可执行文件所属app bundle及进程开始时间；防同PID复用，并校验停止会话token。此验证不是Darwin发送者认证：公共通知可能被同权限进程伪造或干扰，不能声称为可信音源凭证。
4. 微信内无系统呼叫记录时，可在无原生通话的条件下走新来源3。已有worker时不新开第二份。系统元数据存在但归属不明、会议或本机电话来源冲突时拒绝新来源。CT同时上报微信时，只有确认唯一、已连接、非telephony的微信系统provider才用于区分该冲突，不以唯一任意通话猜微信。
5. 新来源只接受自身会话的stop；CallKit快照/单次变化和CT断开不能任意结束它。成功停用、退出聊天模式、音频中断、媒体服务重置、关闭开关、微信进程退出或8秒心跳失联会结束录制。
6. 复用原helper、状态进度、令牌化控制文件和退出/音频校验。spawn、UI或通知不代表录音成功。仅校验通过才发布MP3；微信直连已确认来源但无系统联系人名时命名为“微信-未知联系人”，重名沿用原防覆盖序号。未扩充82的联系人获取规则。

## 重要限制

- 这是音频会话推断，不是微信业务层“对方已接听”的证明。可包含拨号等待阶段；若微信其他功能采用相同配置，存在误判可能。微信若绕开这些公开setter，或不采用聊天模式，也可能漏报。
- 未尝试在已经激活但探针未观察到激活的半通电话中途接管；安装后完全结束再重开微信。
- 既有CallKit/CT先启动worker时，新增提示不夺取其停止权。并发来电、回切与系统状态时序仍须真机测试。
- 采音继续使用既有私有系统音源，不按微信PID隔离；PID验证只约束事件声明对象，不把全局音源变成微信专属音源。用户应先取得通话参与者同意。
- 默认OFF。先测试微信内拨出、微信内接听以及CallKit接听，再分别测试听筒/免提/蓝牙、语音消息不误触、拒接/取消/挂断、关闭开关、电话打入打断。
- 本地C协议/源码合同与arm64e对象编译不是iOS运行验证；云端完整链接签名打包成功也不等于真机双向声音成功。

## 日志

SpringBoard沿用 `/var/mobile/Documents/CallRecordings/Diagnostics/HaogeCallRecorder-recording.log` 与helper日志。微信进程另写自身容器的 `Library/Logs/HaogeSpringTwelve/HaogeWeChatDirect.log`，限64KiB，记录加载/授权/音频阶段/notify错误，不记录私人通话信息。不要上传录音内容以诊断触发问题。

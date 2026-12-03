# WeChat 8.0.69 direct-call diagnostic phase

This 5.2.0-76 candidate adds a narrowly filtered, observation-only module for `com.tencent.xin` (WeChat 8.0.69; process-name fallbacks are `WeChat` and `MicroMessenger`). The target is both direct voice and direct video calls.

## What it records

When the existing default-OFF VoIP recording switch is ON, the module records:

- WeChat bundle/process/version metadata;
- `AVAudioSession` category, mode, input availability and route changes;
- audio-session activation/category/mode calls after forwarding them unchanged;
- foreground/background and audio interruption/route notifications;
- the visible top view-controller class;
- candidate loaded class/selector names containing `voip`, `voice`, `video`, `call`, `rtc` or `audio`.

The output is:

`/var/mobile/Documents/CallRecordings/Diagnostics/HaogeWeChat-direct-diagnostics.log`

## Important boundary

This phase does **not** start the realtime helper, does not capture PCM, does not call an unknown WeChat private selector, and does not claim that an audio session is a connected call. It is intended to collect one direct voice-call trace, one direct video-call trace, one ordinary voice-message trace, and one idle trace. Those traces are needed before selecting a target-specific connected/ended hook.

Existing SpringBoard/MobilePhone CallKit recording behavior is not changed in this candidate. Unrelated collection modules are explicitly gated out of the WeChat process.

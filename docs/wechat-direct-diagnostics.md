# WeChat 8.0.69 direct-call diagnostic phase

This observation-only module is filtered for `com.tencent.xin` (WeChat 8.0.69; process-name fallbacks are `WeChat` and `MicroMessenger`). The target is both direct voice and direct video calls. The post-78 revision repairs diagnostics visibility, not direct-call recording.

## What it records

When the existing default-OFF VoIP recording switch is ON, the module records:

- WeChat bundle/process/version metadata;
- `AVAudioSession` category, mode, input availability and route changes;
- audio-session activation/category/mode calls after forwarding them unchanged;
- foreground/background and audio interruption/route notifications;
- the visible top view-controller class;
- candidate loaded class/selector names containing `voip`, `voice`, `video`, `call`, `rtc` or `audio`.

## Log locations and infrastructure markers

The authoritative log is inside the **WeChat data container**, not global mobile Documents:

`Documents/HaogeCallRecorder/Diagnostics/HaogeWeChat-direct-diagnostics.log`

If that location cannot be written, it falls back **within the same container** to:

`Library/Caches/HaogeCallRecorder/Diagnostics/HaogeWeChat-direct-diagnostics.log`

Use Filza's Apps Manager to open WeChat's data container, then follow the relative path. Do not choose the app bundle container. Both paths keep at most the current 128 KiB log and one `.previous` file. The old global path `/var/mobile/Documents/CallRecordings/Diagnostics/HaogeWeChat-direct-diagnostics.log` is only a best-effort mirror; if rejected, logging continues in the container and reports numeric error domain/code. No sandbox permissions are changed.

A minimal `bootstrap-v2 loaded` marker and preference/file-health reports are written even when opt-in is OFF or unreadable. They contain only module/version/health information, not audio state, controller names, runtime class lists, contacts, chat messages, device route names/UIDs, preference dictionaries or full container paths. All detailed diagnostics still require the original default-OFF switch. `effectiveKey=missing enabled=0` is not proof that the user turned it off. Direct-file errors and effective config state are reported separately; fallback defaults may still be readable when the direct file is not.

Observers are installed even on OFF startup. A later config change or foreground reload can activate opted-in diagnostics without restarting WeChat. Delayed enumeration is cancelled on a state-generation change and runs at most once per process. Audio/UI snapshots use the main queue, file writes use a bounded serial queue, and successful API calls do not read NSError output slots.

For initial testing, **only reopen WeChat** and look for the bootstrap marker; no connected call is required. If enabled is confirmed, compare idle, ordinary voice message, direct voice and direct video traces. If neither container path exists, use `[HaogeWeChatDirect]` system log markers to distinguish injection from write failures. No file still does not prove a particular cause.

## Important boundary

This phase does **not** start the realtime helper, does not capture PCM, does not call an unknown WeChat private selector, and does not claim that an audio session is a connected call. It is intended to collect one direct voice-call trace, one direct video-call trace, one ordinary voice-message trace, and one idle trace. Those traces are needed before selecting a target-specific connected/ended hook.

Existing SpringBoard/MobilePhone CallKit recording behavior is not changed in this candidate. Unrelated collection modules are explicitly gated out of the WeChat process.

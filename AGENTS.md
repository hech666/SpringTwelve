# SpringTwelve

- 这是 Theos/Logos 工程，设备端无法完整编译；不要使用 `luros_project_build`。
- 唯一出包方式：GitHub Actions 的「设置合集 Roothide」工作流（`.github/workflows/build.yml`）。推送 `main` 或 `experiment/liquidglass-merge`，或在 Actions 里手动 `workflow_dispatch`。
- CI 使用 `PACKAGE_VERSION=5.2.4-${GITHUB_RUN_NUMBER} sh build.sh roothide`，产物在 workflow artifacts 的 `SettingsCollection-Roothide-*`。
- 本地只能做源码/语法检查，例如：
  `clang -fsyntax-only -arch arm64e -fobjc-arc -fblocks -DTHEOS_LEAN_AND_MEAN -ISources/Liquid/Headers -ISources/Liquid/Sources -ISources/Liquid/Sources/Native -ISources/Liquid/Sources/Volume -ISources/Liquid/PrivateHeaders <file.m>`
- 无法在设备端安装或运行验证；不要声称功能已通过设备测试。

## SquidExtender 重打包（工作区 external 脚本）

- `luros-project.json` 的 `external.script` 指向 `luros/repack-squidextender-roothide.sh`，只用于把 `Attachments/4e953c42-16dc-4f79-8b4e-79a058d3c78f` 的 rootless SquidExtender 3.7.4-2 重打包成 roothide 单 arm64e 包；它不构建本仓库的 Theos 工程，SpringTwelve 本体仍只走 GitHub Actions。
- 该脚本通过 `luros_project_build` 生成 `com.axs.squidextender_3.7.4-2_iphoneos-arm64e.deb`：去掉包内 `var/jb` 前缀，把 4 个 Mach-O 裁成 arm64e 单架构并重新 `ldid -S` 签名。

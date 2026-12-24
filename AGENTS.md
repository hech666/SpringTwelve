# SpringTwelve

- 这是 Theos/Logos 工程，设备端无法完整编译；不要使用 `luros_project_build`。
- 唯一出包方式：GitHub Actions 的「设置合集 Roothide」工作流（`.github/workflows/build.yml`）。推送 `main` 或 `experiment/liquidglass-merge`，或在 Actions 里手动 `workflow_dispatch`。
- CI 使用 `PACKAGE_VERSION=5.2.4-${GITHUB_RUN_NUMBER} sh build.sh roothide`，产物在 workflow artifacts 的 `SettingsCollection-Roothide-*`。
- 本地只能做源码/语法检查，例如：
  `clang -fsyntax-only -arch arm64e -fobjc-arc -fblocks -DTHEOS_LEAN_AND_MEAN -ISources/Liquid/Headers -ISources/Liquid/Sources -ISources/Liquid/Sources/Native -ISources/Liquid/Sources/Volume -ISources/Liquid/PrivateHeaders <file.m>`
- 无法在设备端安装或运行验证；不要声称功能已通过设备测试。

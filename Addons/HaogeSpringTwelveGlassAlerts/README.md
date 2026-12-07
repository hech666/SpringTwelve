# 玻璃弹窗模块（93 基线 + 总开关）

这是并入设置合集主库的源码 addon，不是额外 tweak、package 或独立设置页。普通/远程弹窗逻辑及固定材质参数沿用 5.2.0-93。

## 开关

入口：设置合集 → 杂七杂八 → 玻璃弹窗 → 启用玻璃弹窗。

- 使用现有主域 `com.haoge.springtwelve` 的唯一新键 `glassAlertsEnabled`，默认开启，以保持 93 的既有默认行为。
- 沿用原设置控制器的原子写入、错误提示及配置存储，不创建新文件路径或独立配置域。
- **更改后须点击右上角“注销”生效**，不自动注销/重启，也不动态拆除正在显示的弹窗。
- SpringBoard 收到 launch/active 通知后，离开 constructor 栈，在主队列单次安装块中读取现有 Config 快照。缺键或非 NSNumber 沿用开启；NSNumber 按 boolValue 处理。
- 关闭状态消费本次启动安装机会而不调用 `HaogeSpringTwelveGlassAlertsInstallHooks()`；同次 SpringBoard 生命周期内后续 active 通知不会重新安装，直至用户注销。
- 启用状态仍使用普通弹窗 328pt 宽、34pt 圆角、50pt 按钮、10pt 间距及超薄材质；远程授权弹窗保留独立布局和原有 iOS15–17/extension 门禁。

## 边界

仍在原主 dylib 中编译五个 `.m`，无新 filter、target、subproject 或额外 PreferenceBundle。未修改原录音、微信、TouchFlow、共享存储实现及普通/远程弹窗呈现源码。

源码来自对指定上传包的语义重建，并非作者原始源码。静态合同与对象编译不能代替完整 RootHide 打包或真机验证。关闭仅表示本模块不安装 hook，不会关闭其他插件；试装时请停用原 GlassSuiteX 或同类弹窗美化插件。

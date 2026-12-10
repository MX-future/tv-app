# Agent 指引

## 项目概况

- 这是一个 Flutter 电视直播应用，使用 Dart 3。
- 应用入口在 `lib/main.dart`，全局状态由 `lib/state/app_state.dart` 管理，并通过 `AppScope` 提供给页面。
- 页面位于 `lib/pages/`，数据模型位于 `lib/models/`，网络与播放列表解析位于 `lib/services/`。
- 播放器使用 `media_kit` / `media_kit_video`；本地设置、收藏和最近播放使用 `shared_preferences`。
- 内置离线播放列表位于 `assets/playlists/`，资源声明在 `pubspec.yaml`。

## 修改约定

- 保持现有中文界面文案和深色 Material 3 视觉风格。
- 频道加载、换台、EPG 和持久化均有异步流程；提交异步结果前要确认请求仍然有效，避免旧结果覆盖新状态。
- 频道的备用播放地址通过 `AppState.candidateUrls` 提供；保留播放失败后自动尝试备用地址的行为。
- EPG 按节目单地址和日期缓存；切换频道或直播源时避免显示上一频道或上一源的数据。
- 新增/修改自定义直播源时校验为有效的 HTTP(S) URL。
- 对 SharedPreferences 中的 JSON 数据按条解析，单条损坏数据不应阻断应用启动。
- 不要提交构建产物、设备日志或本机 SDK 配置。

## 常用命令

```bash
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d <设备 ID>
```

真机调试时先运行 `flutter devices` 确认设备，再使用 `flutter run -d <设备 ID>`；运行期间可在终端查看 Flutter 和原生平台日志。

## 当前调试记录

- 最近检测到的 Android 真机：`PLB110`，设备 ID `3B158R009MY00000`，Android 17（API 37）。
- 最近一次 `flutter run -d 3B158R009MY00000` 未能完成编译：Gradle 从 Google Maven 下载 `com.android:zipflinger:8.11.1` 时 TLS 握手被远端中断。应用尚未安装到该设备；恢复依赖下载后应重试构建和启动验证。

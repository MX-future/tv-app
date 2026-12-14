import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/home_page.dart';
import 'state/app_state.dart';
import 'theme/app_palette.dart';

/// 全局状态作用域（InheritedNotifier）。
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState super.notifier,
    required super.child,
  });

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.notifier!;
  }
}

/// 应用根组件。
class TvApp extends StatefulWidget {
  const TvApp({super.key});

  @override
  State<TvApp> createState() => _TvAppState();
}

class _TvAppState extends State<TvApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    // 注入内置离线快照读取能力：所有网络源不可用时仍能展示频道列表
    _state.assetLoader = (path) async {
      try {
        return await rootBundle.loadString(path);
      } catch (_) {
        return null;
      }
    };
    _state.init();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: _state,
      child: MaterialApp(
        title: '电视直播',
        debugShowCheckedModeBanner: false,
        // 只有一套「玄墨」深色皮肤：近纯黑底 + 亮红点缀 + 毛玻璃功能层
        theme: AppTheme.of(AppPalette.ink),
        home: const HomePage(),
      ),
    );
  }
}

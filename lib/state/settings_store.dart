import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/channel.dart';
import '../models/play_source.dart';

/// 本地持久化（收藏 / 最近播放 / 自定义源 / 设置）。
class SettingsStore {
  SettingsStore._(this._prefs);

  final SharedPreferences _prefs;

  static const _kCustomSources = 'custom_sources';
  static const _kFavorites = 'favorites';
  static const _kRecent = 'recent';
  static const _kLastSourceId = 'last_source_id';
  static const _kKeepScreenOn = 'keep_screen_on';
  static const _kWifiOnly = 'wifi_only';
  static const _kDarkMode = 'dark_mode';

  static Future<SettingsStore> create() async {
    final prefs = await SharedPreferences.getInstance();
    return SettingsStore._(prefs);
  }

  // ---------- 自定义源 ----------

  List<PlaySource> get customSources {
    final raw = _prefs.getStringList(_kCustomSources) ?? const [];
    return _decodeList(
      raw,
      (value) => PlaySource.fromJson(value as Map<String, dynamic>),
    );
  }

  Future<void> setCustomSources(List<PlaySource> sources) async {
    await _prefs.setStringList(
      _kCustomSources,
      sources.map((s) => jsonEncode(s.toJson())).toList(),
    );
  }

  // ---------- 收藏 ----------

  List<String> get favorites => _prefs.getStringList(_kFavorites) ?? const [];

  Future<void> setFavorites(List<String> ids) async {
    await _prefs.setStringList(_kFavorites, ids);
  }

  // ---------- 最近播放 ----------

  List<Channel> get recent {
    final raw = _prefs.getStringList(_kRecent) ?? const [];
    return _decodeList(
      raw,
      (value) => Channel.fromJson(value as Map<String, dynamic>),
    );
  }

  List<T> _decodeList<T>(List<String> raw, T Function(Object?) decode) {
    final result = <T>[];
    for (final item in raw) {
      try {
        result.add(decode(jsonDecode(item)));
      } on FormatException {
        // Skip individual damaged entries so one bad preference cannot block startup.
      } on TypeError {
        // Stored data may come from an older app version with a different shape.
      }
    }
    return result;
  }

  Future<void> setRecent(List<Channel> channels) async {
    await _prefs.setStringList(
      _kRecent,
      channels.map((c) => jsonEncode(c.toJson())).toList(),
    );
  }

  // ---------- 其他 ----------

  String? get lastSourceId => _prefs.getString(_kLastSourceId);

  Future<void> setLastSourceId(String id) async {
    await _prefs.setString(_kLastSourceId, id);
  }

  bool get keepScreenOn => _prefs.getBool(_kKeepScreenOn) ?? true;

  Future<void> setKeepScreenOn(bool value) async {
    await _prefs.setBool(_kKeepScreenOn, value);
  }

  /// 仅 WiFi 下播放（移动数据时弹窗提醒）
  bool get wifiOnly => _prefs.getBool(_kWifiOnly) ?? false;

  Future<void> setWifiOnly(bool value) async {
    await _prefs.setBool(_kWifiOnly, value);
  }

  /// 夜间主题（晨雾 / 液态光）
  bool get darkMode => _prefs.getBool(_kDarkMode) ?? false;

  Future<void> setDarkMode(bool value) async {
    await _prefs.setBool(_kDarkMode, value);
  }
}

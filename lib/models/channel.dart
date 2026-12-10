/// 电视频道模型。
class Channel {
  const Channel({
    required this.name,
    required this.group,
    required this.url,
    this.tvgName,
    this.logo,
    this.sourceName,
    this.altUrls = const [],
    this.recentAt,
  });

  /// 频道显示名（如 "CCTV-1综合"）
  final String name;

  /// 分组（group-title）
  final String group;

  /// 直播流地址（首选）
  final String url;

  /// 频道短名（tvg-name，用于 EPG 匹配）
  final String? tvgName;

  /// 台标地址（tvg-logo）
  final String? logo;

  /// 所属源名称
  final String? sourceName;

  /// 备用播放地址（来自其他源的同名频道，主地址失败时依次尝试）
  final List<String> altUrls;

  /// 最近观看时间（仅最近播放列表使用）
  final DateTime? recentAt;

  /// 唯一标识（收藏用）
  String get id => '$name|$url';

  /// 展示用名称：去掉部分源附带的画质标记（`CCTV-1 (720p)` → `CCTV-1`）。
  ///
  /// 只影响展示，[id] 仍基于原始 [name]，避免改动已保存的收藏标识。
  String get displayName {
    final cleaned = name
        .replaceAll(
          RegExp(r'\s*[\(（\[]\s*(?:2160|1080|720|576|480)[pi]?\s*[\)）\]]',
              caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'\s+(?:fhd|uhd|hd|sd)$', caseSensitive: false),
          '',
        )
        .trim();
    return cleaned.isEmpty ? name : cleaned;
  }

  /// EPG 节目单匹配键
  String get epgKey => tvgName ?? name;

  /// 频道名归一化（用于跨源匹配同名频道）。
  ///
  /// 忽略大小写、空白与连接符号，并去掉画质后缀（`(720p)`、`HD`、`高清` 等），
  /// 使 `CCTV-1`、`CCTV1`、`CCTV-1 (720p)` 视为同一频道，避免列表里重复出现。
  static String normalizeName(String name) => name
      .toLowerCase()
      // 去掉括号中的分辨率标记：(720p) （1080p） [576i] 等
      .replaceAll(
        RegExp(r'[\(（\[【]\s*(?:2160|1080|720|576|480)[pi]?\s*[\)）\]】]'),
        '',
      )
      // 去掉结尾的画质词
      .replaceAll(RegExp(r'(?:hd|sd|高清|超清|标清|蓝光)$'), '')
      .replaceAll(RegExp(r'[\s\-+．.·_]'), '');

  String get normalizedKey => normalizeName(epgKey);

  /// 全部候选播放地址（主地址 + 备用）
  List<String> get candidates => [url, ...altUrls];

  Channel withAltUrls(List<String> alts) => Channel(
        name: name,
        group: group,
        url: url,
        tvgName: tvgName,
        logo: logo,
        sourceName: sourceName,
        altUrls: alts,
        recentAt: recentAt,
      );

  Channel withRecentAt(DateTime t) => Channel(
        name: name,
        group: group,
        url: url,
        tvgName: tvgName,
        logo: logo,
        sourceName: sourceName,
        altUrls: altUrls,
        recentAt: t,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'group': group,
        'url': url,
        'tvgName': tvgName,
        'logo': logo,
        'sourceName': sourceName,
        'altUrls': altUrls,
        'recentAt': recentAt?.toIso8601String(),
      };

  factory Channel.fromJson(Map<String, dynamic> json) => Channel(
        name: json['name'] as String? ?? '未知频道',
        group: json['group'] as String? ?? '未分组',
        url: json['url'] as String? ?? '',
        tvgName: json['tvgName'] as String?,
        logo: json['logo'] as String?,
        sourceName: json['sourceName'] as String?,
        altUrls: (json['altUrls'] as List?)?.cast<String>() ?? const [],
        recentAt: json['recentAt'] != null
            ? DateTime.tryParse(json['recentAt'] as String)
            : null,
      );
}

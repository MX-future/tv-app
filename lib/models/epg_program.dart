/// EPG 加载结果。
///
/// 用于区分「当天确实没有节目」与「节目单拉取失败」：
/// 前者是空列表且 [error] 为 null，后者 [error] 非 null。
class EpgLoadResult {
  const EpgLoadResult(this.programs, {this.error});

  final List<EpgProgram> programs;

  /// 非 null 表示拉取或解析失败，此时 [programs] 为空。
  final String? error;

  bool get failed => error != null;

  static const EpgLoadResult empty = EpgLoadResult(<EpgProgram>[]);
}

/// EPG 节目单条目。
class EpgProgram {
  const EpgProgram({
    required this.start,
    required this.end,
    required this.channel,
    required this.title,
    this.desc,
  });

  final DateTime start;
  final DateTime end;
  final String channel;
  final String title;
  final String? desc;

  bool get isNow {
    final now = DateTime.now();
    return now.isAfter(start) && now.isBefore(end);
  }

  factory EpgProgram.fromJson(Map<String, dynamic> json) => EpgProgram(
        start: DateTime.parse(json['start'] as String),
        end: DateTime.parse(json['end'] as String),
        channel: json['channel'] as String,
        title: json['title'] as String,
        desc: json['desc'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'channel': channel,
        'title': title,
        'desc': desc,
      };
}

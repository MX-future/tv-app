import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// 频道台标渲染：优先图片，失败则回落到「品牌色首字」。
///
/// 卡片底色由外层父组件提供（白玻璃卡 / 深玻璃卡），本组件只负责内容，
/// 因此同一份代码在日间与夜间都能用。
class ChannelLogo extends StatefulWidget {
  const ChannelLogo({
    super.key,
    this.logoUrl,
    required this.name,
    this.size = 44,
    this.borderRadius = 8,
  });

  final String? logoUrl;
  final String name;
  final double size;
  final double borderRadius;

  /// 频道品牌色（来自固定的品牌色表，按名称稳定散列）。
  static Color brandColor(String name) {
    var hash = 0x811c9dc5;
    for (final unit in name.trim().runes) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return _brandColors[hash % _brandColors.length];
  }

  static const _brandColors = <Color>[
    Color(0xFFD9524B),
    Color(0xFF3F79C9),
    Color(0xFF8558C4),
    Color(0xFFD08F2E),
    Color(0xFF2C9B84),
    Color(0xFFB84E77),
    Color(0xFF4E5E78),
    Color(0xFF6B9450),
    Color(0xFFDE7A36),
    Color(0xFF4682BF),
    Color(0xFFC4545E),
    Color(0xFF538F6F),
    Color(0xFFC7672F),
    Color(0xFF2F7FA8),
    Color(0xFF7E5BAA),
    Color(0xFFB8556B),
  ];

  /// 台标短标：`CCTV-1` → `C1`，`湖南卫视` → `湖`。
  ///
  /// 旧实现取名称**末尾两字**，`CCTV-1 (720p)` 会渲染成 `p)` 这种垃圾；
  /// 现在按语义取前缀/首字，任何源命名都能得到干净的标签。
  static String shortLabel(String name) {
    final n = name.trim();
    if (n.isEmpty) return '?';
    final cctv = RegExp(
      r'^cctv[-\s]?(\d+)',
      caseSensitive: false,
    ).firstMatch(n);
    if (cctv != null) return 'C${cctv.group(1)}';
    for (final prefix in const ['中国', '中央', '上海', '北京']) {
      if (n.startsWith(prefix) && n.length > prefix.length) {
        return n.substring(prefix.length, prefix.length + 1);
      }
    }
    return n.substring(0, 1);
  }

  @override
  State<ChannelLogo> createState() => _ChannelLogoState();
}

class _ChannelLogoState extends State<ChannelLogo> {
  List<String> _urls = const [];
  int _urlIndex = 0;

  @override
  void initState() {
    super.initState();
    _urls = _buildCandidates(widget.logoUrl);
  }

  @override
  void didUpdateWidget(covariant ChannelLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.logoUrl != widget.logoUrl) {
      _urls = _buildCandidates(widget.logoUrl);
      _urlIndex = 0;
    }
  }

  /// 生成台标候选地址：原始地址 → raw.githubusercontent → com 域名。
  static List<String> _buildCandidates(String? logoUrl) {
    if (logoUrl == null || logoUrl.isEmpty) return const [];
    final list = <String>[logoUrl];
    final match = RegExp(
      r'/tv/([^/?#]+\.(?:png|jpg|jpeg))',
    ).firstMatch(logoUrl);
    if (match != null) {
      final file = match.group(1)!;
      const mirrors = [
        'https://raw.githubusercontent.com/fanmingming/live/main/tv/',
        'https://live.fanmingming.com/tv/',
      ];
      for (final m in mirrors) {
        final alt = '$m$file';
        if (alt != logoUrl && !list.contains(alt)) list.add(alt);
      }
    }
    return list;
  }

  /// 是否尝试加载远端台标图。
  ///
  /// 各源提供的台标多为「白色透明 PNG」，是为深色底设计的；现在台标卡是
  /// 白玻璃底，贴上去几乎隐形。所以默认走品牌色首字，保证任何源都清晰。
  static const bool useRemoteLogo = false;

  @override
  Widget build(BuildContext context) {
    if (!useRemoteLogo || _urls.isEmpty || _urlIndex >= _urls.length) {
      return _label();
    }
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Image.network(
        _urls[_urlIndex],
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) {
          if (_urlIndex < _urls.length - 1) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _urlIndex++);
            });
          }
          return _label();
        },
      ),
    );
  }

  Widget _label() {
    final palette = AppPalette.of(context);
    final label = ChannelLogo.shortLabel(widget.name);
    // 夜间统一近白（深底上用品牌色会脏），日间用品牌色
    final color = palette.tileText ?? ChannelLogo.brandColor(widget.name);
    final fontSize = label.length <= 2
        ? widget.size * 0.46
        : widget.size * 0.36;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: widget.size * 0.12),
          child: Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

/// 频道台标卡：白玻璃底 + 台标（图片或品牌字）。
///
/// 网格里几十个格子都只是「半透明白 + 1px 描边」，不挂 BackdropFilter。
class ChannelBadge extends StatelessWidget {
  const ChannelBadge({
    super.key,
    this.logoUrl,
    required this.name,
    this.size = 56,
    this.radius = 15,
    this.innerSize,
  });

  final String? logoUrl;
  final String name;
  final double size;
  final double radius;
  final double? innerSize;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.tileFill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.tileBorder),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow.withValues(alpha: p.cardShadow.a * 0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
            spreadRadius: -6,
          ),
        ],
      ),
      child: ChannelLogo(
        logoUrl: logoUrl,
        name: name,
        size: innerSize ?? size * 0.62,
        borderRadius: radius,
      ),
    );
  }
}

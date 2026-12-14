import 'dart:async';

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
    this.height,
    this.borderRadius = 8,
  });

  final String? logoUrl;
  final String name;

  /// 可用画布宽。台标素材多为 2:1 横图，画布越宽，图能画得越大。
  final double size;

  /// 画布高，默认与 [size] 相同（正方形）。
  final double? height;
  final double borderRadius;

  double get _h => height ?? size;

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

  /// 当前地址已重试次数与「重试已在排队」标记，避免 errorBuilder 反复触发时叠请求。
  int _attempt = 0;
  bool _recovering = false;

  /// 首帧后再发请求：网格一屏几十个台标如果同时打 gitee 的 raw，
  /// 靠后的几个会被限流（实测 CCTV-15、河南卫视）。按到达顺序错开 80ms。
  bool _started = false;
  Timer? _startTimer;
  static int _tick = 0;

  static const int _maxAttempts = 3;
  static const List<int> _backoffMs = [400, 1000, 2500];

  @override
  void initState() {
    super.initState();
    _urls = _buildCandidates(widget.logoUrl);
    _startLater();
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    super.dispose();
  }

  void _startLater() {
    _startTimer?.cancel();
    _started = false;
    final delay = (_tick++ % 10) * 80;
    _startTimer = Timer(Duration(milliseconds: delay), () {
      if (mounted) setState(() => _started = true);
    });
  }

  @override
  void didUpdateWidget(covariant ChannelLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.logoUrl != widget.logoUrl) {
      _urls = _buildCandidates(widget.logoUrl);
      _urlIndex = 0;
      _attempt = 0;
      _recovering = false;
      _startLater();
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
  /// 各源提供的台标是「白色透明 PNG」，为深色底设计。当前只有一套近黑皮肤，
  /// 格子底色比页面略亮（约 #1F1F21），正好是这个用途，所以直接开图；
  /// 加载中/失败/无地址时仍回落到品牌色首字，网格不会出现空格。
  static const bool useRemoteLogo = true;

  @override
  Widget build(BuildContext context) {
    if (!useRemoteLogo || !_started || _urls.isEmpty || _urlIndex >= _urls.length) {
      return _label();
    }
    // 解码宽度按实际显示尺寸取，避免把几百像素的 PNG 全解进内存
    final cacheWidth =
        (widget.size * MediaQuery.devicePixelRatioOf(context)).round();
    return SizedBox(
      width: widget.size,
      height: widget._h,
      child: Image.network(
        _urls[_urlIndex],
        // 重试时换 key，强制重建 Image 重新发起请求
        key: ValueKey('$_urlIndex#$_attempt'),
        width: widget.size,
        height: widget._h,
        fit: BoxFit.contain,
        cacheWidth: cacheWidth,
        // 图未到 → 显示首字；图到了 → 换图。不能用 loadingBuilder 判断：
        // 连接已建立但还没收到第一个字节时它给的是 progress == null，
        // 那一瞬间既没有图也没有占位，格子会是空的（实测 CCTV-15 就白了）。
        frameBuilder: (context, child, frame, wasSync) {
          if (wasSync || frame != null) return child;
          return _label();
        },
        errorBuilder: (_, _, _) {
          _scheduleRecovery();
          return _label();
        },
      ),
    );
  }

  /// 失败后按退避重试，仍失败再换下一个候选地址。
  ///
  /// gitee 的 raw 在几十个台标同时请求时会偶发拒绝，直接落到首字太急。
  void _scheduleRecovery() {
    if (_recovering) return;
    _recovering = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await Future<void>.delayed(
        Duration(
          milliseconds: _backoffMs[_attempt.clamp(0, _backoffMs.length - 1)],
        ),
      );
      if (!mounted) return;
      setState(() {
        if (_attempt < _maxAttempts) {
          _attempt++;
        } else if (_urlIndex < _urls.length - 1) {
          _urlIndex++;
          _attempt = 0;
        }
        _recovering = false;
      });
    });
  }

  Widget _label() {
    final palette = AppPalette.of(context);
    final label = ChannelLogo.shortLabel(widget.name);
    // 夜间统一近白（深底上用品牌色会脏），日间用品牌色
    final color = palette.tileText ?? ChannelLogo.brandColor(widget.name);
    final base = widget.size < widget._h ? widget.size : widget._h;
    final fontSize = label.length <= 2 ? base * 0.46 : base * 0.36;
    return SizedBox(
      width: widget.size,
      height: widget._h,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: base * 0.12),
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

/// 频道台标卡：一层很淡的竖向渐变 + 台标（图片或品牌字）。
///
/// 网格里几十个格子都只是「半透明填充」，不挂 BackdropFilter。
/// 不描边：1px 描边在近黑底上会勾出一圈灰线，几十个连排时尤其扎眼；
/// 层次改由「上亮下暗的渐变 + 一层极淡投影」承担。
class ChannelBadge extends StatelessWidget {
  const ChannelBadge({
    super.key,
    this.logoUrl,
    required this.name,
    this.size = 56,
    this.height,
    this.radius = 15,
    this.innerSize,
  });

  final String? logoUrl;
  final String name;
  final double size;

  /// 卡片高度，默认与 [size] 相同。网格里用横向卡（宽 64 高 48）：
  /// 台标素材几乎都是 2:1 以上的横图，方卡上下会各空一半，显得「图标很小」。
  final double? height;
  final double radius;
  final double? innerSize;

  double get _h => height ?? size;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final logoW = innerSize ?? size * 0.88;
    return Container(
      width: size,
      height: _h,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            p.tileFill,
            p.tileFill.withValues(alpha: p.tileFill.a * 0.55),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow.withValues(alpha: p.cardShadow.a * 0.35),
            blurRadius: 9,
            offset: const Offset(0, 4),
            spreadRadius: -5,
          ),
        ],
      ),
      child: ChannelLogo(
        logoUrl: logoUrl,
        name: name,
        size: logoW,
        // 画布跟着卡片的长宽比走，图才不会在方框里被上下留白挤小
        height: logoW * (_h / size),
        borderRadius: radius,
      ),
    );
  }
}

import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// 液态玻璃面板 —— **只给功能层**（导航胶囊、浮层、控件）。
///
/// 三件套齐全才像玻璃：① 深灰半透明填充（近黑底上靠这点亮度立住）
/// ② 135° 渐变细描边（左上亮 → 中段几乎消失 → 右下再起）③ 顶部镜面高光。
/// 缺一件就退回普通 glassmorphism（只是蒙了一层雾）。
///
/// 性能约定：`BackdropFilter` 每次都是一个离屏截屏 + 模糊。**绝不能用在
/// 列表格子上**，几十个实例会直接掉帧；格子用 [SoftCard] 的「假玻璃」，
/// 肉眼分不出，成本几乎为零。
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding,
    this.sigma = 26,
    this.fill,
    this.showSheen = true,
    this.showShadow = true,
    this.showRim = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final double sigma;

  /// 覆盖默认玻璃填充色（用于需要更轻/更重的个别浮层）
  final Color? fill;
  final bool showSheen;
  final bool showShadow;

  /// 1px 渐变描边。贴着屏幕边的面板（如列表页悬浮头部）要关掉：
  /// 描边三面落在屏幕边缘上，会变成一圈多余的细线。
  final bool showRim;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    Widget body = Container(
      decoration: BoxDecoration(
        color: fill ?? p.glassFill,
        borderRadius: borderRadius,
      ),
      foregroundDecoration: showSheen
          ? BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  p.glassSheen,
                  p.glassSheen.withValues(alpha: p.glassSheen.a * 0.2),
                  p.glassSheen.withValues(alpha: 0),
                ],
                stops: const [0, 0.34, 0.62],
              ),
            )
          : null,
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );

    body = ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: body,
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: p.glassShadow,
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                  spreadRadius: -8,
                ),
                BoxShadow(
                  color: p.glassShadow.withValues(alpha: p.glassShadow.a * 0.5),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                  spreadRadius: -1,
                ),
              ]
            : null,
      ),
      child: Stack(
        children: [
          body,
          if (showRim)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _GlassRimPainter(
                    radius: borderRadius,
                    colors: [p.glassRim1, p.glassRim2, p.glassRim3],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 1px 渐变描边（用遮罩味的方式：只画边，不画内部）。
class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter({required this.radius, required this.colors});

  final BorderRadius radius;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.5), radius.topLeft);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
        stops: const [0, 0.45, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_GlassRimPainter old) =>
      old.radius != radius || old.colors != colors;
}

/// 标准材质卡 —— **内容层**用（信息卡、列表容器、按钮底）。
///
/// 按 HIG：玻璃不属于内容层。所以这里只做「半透明填充 + 描边 + 顶部微光」，
/// 不做真实模糊，视觉上仍旧是那张薄片，但没有 GPU 成本。
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding,
    this.topSheen = true,
    this.borderColor,
    this.fill,
    this.showShadow = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;

  /// 顶部一道自上而下淡出的高光（防止整块死白）
  final bool topSheen;
  final Color? borderColor;
  final Color? fill;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: fill ?? p.cardFill,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? p.cardBorder),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: p.cardShadow,
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                  spreadRadius: -14,
                ),
              ]
            : null,
      ),
      foregroundDecoration: topSheen
          ? BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [p.cardTop, p.cardTop.withValues(alpha: 0)],
                stops: const [0, 0.42],
              ),
            )
          : null,
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
  }
}

/// 分组小标题（「央视 19」「热点」这种 10px 标注）。
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: p.textSub,
              letterSpacing: 0.2,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 6), trailing!],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_palette.dart';

/// 天光背景：底色 + 若干柔光团。
///
/// 用径向渐变直接画，而不是「实心圆 + 模糊滤镜」——视觉完全一致，
/// 但不用每帧额外一次离屏模糊，滚动时省一大截 GPU。
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _AuroraPainter(palette.page, palette.blobs),
        size: Size.infinite,
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.page, this.blobs);

  final Color page;
  final List<GlowBlob> blobs;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = page);
    if (size.width <= 0 || size.height <= 0) return;

    for (final blob in blobs) {
      final center = Offset(
        (blob.align.x + 1) / 2 * size.width,
        (blob.align.y + 1) / 2 * size.height,
      );
      final radius = blob.radius * size.width;
      if (radius <= 0) continue;
      final a = blob.color.a;
      final paint = Paint()
        ..shader = RadialGradient(
          // 多段衰减模拟高斯扩散：单段线性收尾会在 72% 处留下一圈可见边缘
          colors: [
            blob.color,
            blob.color.withValues(alpha: a * 0.92),
            blob.color.withValues(alpha: a * 0.58),
            blob.color.withValues(alpha: a * 0.24),
            blob.color.withValues(alpha: 0),
          ],
          stops: const [0, 0.38, 0.62, 0.83, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.page != page || old.blobs != blobs;
}

/// 页面外壳：天光背景 + 状态栏图标黑白适配。
class AuroraScaffold extends StatelessWidget {
  const AuroraScaffold({
    super.key,
    required this.child,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget child;
  final Widget? bottomNavigationBar;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final overlay = palette.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: palette.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        body: Stack(
          fit: StackFit.expand,
          children: [const AuroraBackground(), child],
        ),
        bottomNavigationBar: bottomNavigationBar,
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// 背景柔光团：一颗模糊的大色斑，压在玻璃后面才有「环境光」可折射。
@immutable
class GlowBlob {
  const GlowBlob({
    required this.color,
    required this.align,
    required this.radius,
  });

  /// 已含透明度的颜色
  final Color color;

  /// 圆心位置（-1 ~ 1，与屏幕对齐）
  final Alignment align;

  /// 半径，相对屏幕宽度（0.5 ≈ 半屏宽）
  final double radius;
}

/// 应用配色与材质令牌。
///
/// 只有两套：日间「晨雾」与夜间「液态光」。结构完全一致，只换值，
/// 所以主题切换等于一次重建而不是两套布局。
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.dark,
    required this.page,
    required this.blobs,
    required this.text,
    required this.textSub,
    required this.text3,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.accentBorder,
    required this.ok,
    required this.okSoft,
    required this.warn,
    required this.danger,
    required this.glassFill,
    required this.glassRim1,
    required this.glassRim2,
    required this.glassRim3,
    required this.glassSheen,
    required this.glassShadow,
    required this.cardFill,
    required this.cardTop,
    required this.cardBorder,
    required this.cardShadow,
    required this.fieldFill,
    required this.fieldBorder,
    required this.tileFill,
    required this.tileBorder,
    required this.tileText,
    required this.divider,
    required this.livePill,
    required this.videoShadow,
    required this.snackBg,
  });

  final bool dark;

  // ---------- 底 ----------
  final Color page;
  final List<GlowBlob> blobs;

  // ---------- 字 ----------
  final Color text;
  final Color textSub;
  final Color text3;

  /// 强调色（选中态、状态点、主按钮描边）
  final Color accent;

  /// 强调色的文字版本（在浅底上更深一档，保证对比度）
  final Color accentText;
  final Color accentSoft;
  final Color accentBorder;

  final Color ok;
  final Color okSoft;

  /// 缓冲中 / 备用源提示
  final Color warn;
  final Color danger;

  // ---------- 液态玻璃（功能层：导航、浮层） ----------
  final Color glassFill;

  /// 135° 渐变描边三段：左上亮 → 中段几乎消失 → 右下再起
  final Color glassRim1;
  final Color glassRim2;
  final Color glassRim3;

  /// 顶部镜面高光
  final Color glassSheen;
  final Color glassShadow;

  // ---------- 标准材质（内容层：信息卡、搜索框） ----------
  final Color cardFill;
  final Color cardTop;
  final Color cardBorder;
  final Color cardShadow;

  final Color fieldFill;
  final Color fieldBorder;

  /// 频道台标卡
  final Color tileFill;
  final Color tileBorder;

  /// 台标占位文字色（日间用频道品牌色，夜间统一近白）
  final Color? tileText;

  final Color divider;
  final Color livePill;
  final Color videoShadow;
  final Color snackBg;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? AppPalette.day;

  /// 主题一 · 晨雾（日间）
  static const day = AppPalette(
    dark: false,
    page: Color(0xFFEFF7FB),
    blobs: [
      GlowBlob(
        color: Color(0x9EA6E2F4),
        align: Alignment(-0.625, -0.743),
        radius: 0.53,
      ),
      GlowBlob(
        color: Color(0xA8B7EFDC),
        align: Alignment(0.688, 0.143),
        radius: 0.47,
      ),
      GlowBlob(
        color: Color(0x80DAD6FB),
        align: Alignment(0.313, 0.914),
        radius: 0.56,
      ),
      GlowBlob(
        color: Color(0x61FFE7C9),
        align: Alignment(0.688, 0.543),
        radius: 0.375,
      ),
    ],
    text: Color(0xFF22414E),
    textSub: Color(0xFF56717E),
    text3: Color(0xFF93AAB6),
    accent: Color(0xFF1AAE9A),
    accentText: Color(0xFF0E8E7E),
    accentSoft: Color(0x1F1AAE9A),
    accentBorder: Color(0x4D1AAE9A),
    ok: Color(0xFF22B07F),
    okSoft: Color(0x2922B07F),
    warn: Color(0xFFC98A1B),
    danger: Color(0xFFD9503F),
    glassFill: Color(0xB8FCFCFE),
    glassRim1: Color(0xE6FFFFFF),
    glassRim2: Color(0x29FFFFFF),
    glassRim3: Color(0x8CFFFFFF),
    glassSheen: Color(0x4DFFFFFF),
    glassShadow: Color(0x291C4862),
    cardFill: Color(0xADFFFFFF),
    cardTop: Color(0x42FFFFFF),
    cardBorder: Color(0xB8FFFFFF),
    cardShadow: Color(0x381C4862),
    fieldFill: Color(0x85FFFFFF),
    fieldBorder: Color(0xC7FFFFFF),
    tileFill: Color(0xBDFFFFFF),
    tileBorder: Color(0xE6FFFFFF),
    tileText: null,
    divider: Color(0x1422414E),
    livePill: Color(0x6B0C2626),
    videoShadow: Color(0x6B1C4862),
    snackBg: Color(0xFF23414E),
  );

  /// 主题二 · 液态光（夜间）
  static const night = AppPalette(
    dark: true,
    page: Color(0xFF080A0F),
    blobs: [
      GlowBlob(
        color: Color(0x6B2C6BE0),
        align: Alignment(-0.625, -0.714),
        radius: 0.56,
      ),
      GlowBlob(
        color: Color(0x661FBFAA),
        align: Alignment(0.688, 0.186),
        radius: 0.47,
      ),
      GlowBlob(
        color: Color(0x4D4E5BD6),
        align: Alignment(0.188, 0.886),
        radius: 0.53,
      ),
    ],
    text: Color(0xFFEDF3F8),
    textSub: Color(0xA3DCE8F2),
    text3: Color(0x6BC8D7E4),
    accent: Color(0xFF4FE0C4),
    accentText: Color(0xFF79EBD4),
    accentSoft: Color(0x244FE0C4),
    accentBorder: Color(0x4D4FE0C4),
    ok: Color(0xFF4FE0C4),
    okSoft: Color(0x2E4FE0C4),
    warn: Color(0xFFFFC46B),
    danger: Color(0xFFFF6B6B),
    glassFill: Color(0xB826262B),
    glassRim1: Color(0x6BFFFFFF),
    glassRim2: Color(0x0FFFFFFF),
    glassRim3: Color(0x33FFFFFF),
    glassSheen: Color(0x26FFFFFF),
    glassShadow: Color(0x8C000000),
    cardFill: Color(0xAD22242A),
    cardTop: Color(0x0FFFFFFF),
    cardBorder: Color(0x1AFFFFFF),
    cardShadow: Color(0x99000000),
    fieldFill: Color(0x0EFFFFFF),
    fieldBorder: Color(0x1CFFFFFF),
    tileFill: Color(0x12FFFFFF),
    tileBorder: Color(0x24FFFFFF),
    tileText: Color(0xE6FFFFFF),
    divider: Color(0x14FFFFFF),
    livePill: Color(0x73060A10),
    videoShadow: Color(0xE6000000),
    snackBg: Color(0xFF2C2C2E),
  );

  @override
  AppPalette copyWith({
    bool? dark,
    Color? page,
    List<GlowBlob>? blobs,
    Color? text,
    Color? textSub,
    Color? text3,
    Color? accent,
    Color? accentText,
    Color? accentSoft,
    Color? accentBorder,
    Color? ok,
    Color? okSoft,
    Color? warn,
    Color? danger,
    Color? glassFill,
    Color? glassRim1,
    Color? glassRim2,
    Color? glassRim3,
    Color? glassSheen,
    Color? glassShadow,
    Color? cardFill,
    Color? cardTop,
    Color? cardBorder,
    Color? cardShadow,
    Color? fieldFill,
    Color? fieldBorder,
    Color? tileFill,
    Color? tileBorder,
    Color? tileText,
    Color? divider,
    Color? livePill,
    Color? videoShadow,
    Color? snackBg,
  }) {
    return AppPalette(
      dark: dark ?? this.dark,
      page: page ?? this.page,
      blobs: blobs ?? this.blobs,
      text: text ?? this.text,
      textSub: textSub ?? this.textSub,
      text3: text3 ?? this.text3,
      accent: accent ?? this.accent,
      accentText: accentText ?? this.accentText,
      accentSoft: accentSoft ?? this.accentSoft,
      accentBorder: accentBorder ?? this.accentBorder,
      ok: ok ?? this.ok,
      okSoft: okSoft ?? this.okSoft,
      warn: warn ?? this.warn,
      danger: danger ?? this.danger,
      glassFill: glassFill ?? this.glassFill,
      glassRim1: glassRim1 ?? this.glassRim1,
      glassRim2: glassRim2 ?? this.glassRim2,
      glassRim3: glassRim3 ?? this.glassRim3,
      glassSheen: glassSheen ?? this.glassSheen,
      glassShadow: glassShadow ?? this.glassShadow,
      cardFill: cardFill ?? this.cardFill,
      cardTop: cardTop ?? this.cardTop,
      cardBorder: cardBorder ?? this.cardBorder,
      cardShadow: cardShadow ?? this.cardShadow,
      fieldFill: fieldFill ?? this.fieldFill,
      fieldBorder: fieldBorder ?? this.fieldBorder,
      tileFill: tileFill ?? this.tileFill,
      tileBorder: tileBorder ?? this.tileBorder,
      tileText: tileText ?? this.tileText,
      divider: divider ?? this.divider,
      livePill: livePill ?? this.livePill,
      videoShadow: videoShadow ?? this.videoShadow,
      snackBg: snackBg ?? this.snackBg,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      dark: t < 0.5 ? dark : other.dark,
      page: c(page, other.page),
      blobs: t < 0.5 ? blobs : other.blobs,
      text: c(text, other.text),
      textSub: c(textSub, other.textSub),
      text3: c(text3, other.text3),
      accent: c(accent, other.accent),
      accentText: c(accentText, other.accentText),
      accentSoft: c(accentSoft, other.accentSoft),
      accentBorder: c(accentBorder, other.accentBorder),
      ok: c(ok, other.ok),
      okSoft: c(okSoft, other.okSoft),
      warn: c(warn, other.warn),
      danger: c(danger, other.danger),
      glassFill: c(glassFill, other.glassFill),
      glassRim1: c(glassRim1, other.glassRim1),
      glassRim2: c(glassRim2, other.glassRim2),
      glassRim3: c(glassRim3, other.glassRim3),
      glassSheen: c(glassSheen, other.glassSheen),
      glassShadow: c(glassShadow, other.glassShadow),
      cardFill: c(cardFill, other.cardFill),
      cardTop: c(cardTop, other.cardTop),
      cardBorder: c(cardBorder, other.cardBorder),
      cardShadow: c(cardShadow, other.cardShadow),
      fieldFill: c(fieldFill, other.fieldFill),
      fieldBorder: c(fieldBorder, other.fieldBorder),
      tileFill: c(tileFill, other.tileFill),
      tileBorder: c(tileBorder, other.tileBorder),
      tileText: tileText == null && other.tileText == null
          ? null
          : c(tileText ?? text, other.tileText ?? other.text),
      divider: c(divider, other.divider),
      livePill: c(livePill, other.livePill),
      videoShadow: c(videoShadow, other.videoShadow),
      snackBg: c(snackBg, other.snackBg),
    );
  }
}

/// 把调色板包成 MaterialApp 主题。
class AppTheme {
  const AppTheme._();

  static ThemeData of(AppPalette p) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: p.dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: p.accent,
          onPrimary: p.dark ? const Color(0xFF04231E) : Colors.white,
          secondary: p.accent,
          surface: p.dark ? const Color(0xFF14161B) : const Color(0xFFF7FBFD),
          onSurface: p.text,
          onSurfaceVariant: p.textSub,
          outline: p.dark ? const Color(0xFF3C4048) : const Color(0xFFBFCED6),
          error: p.danger,
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: p.dark ? Brightness.dark : Brightness.light,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      scaffoldBackgroundColor: p.page,
      extensions: [p],
      dividerColor: p.divider,
      textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
      iconTheme: IconThemeData(color: p.textSub, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: p.text),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.snackBg,
        contentTextStyle: const TextStyle(fontSize: 13, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.dark ? const Color(0xFF1B1E24) : Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(
          color: p.textSub,
          fontSize: 13.5,
          height: 1.55,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.fieldFill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.accent, width: 1.4),
        ),
        hintStyle: TextStyle(color: p.text3, fontSize: 13.5),
        labelStyle: TextStyle(color: p.textSub, fontSize: 13.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.dark ? const Color(0xFF04231E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.accentText),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.fieldBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : p.text3,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? p.accent
              : p.dark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.08),
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => Colors.transparent,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
    );
  }
}

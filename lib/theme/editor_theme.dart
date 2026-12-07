import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/editor_settings.dart';

@immutable
class EditorPalette extends ThemeExtension<EditorPalette> {
  const EditorPalette({
    required this.canvasBackground,
    required this.gutterBackground,
    required this.gutterText,
    required this.chromeSurface,
    required this.chromeBorder,
    required this.editorText,
    required this.hintText,
    required this.matchHighlight,
    required this.activeMatchHighlight,
    required this.dirtyBadge,
    required this.readOnlyBadge,
    required this.overlayStyle,
    required this.sidebarSurface,
    required this.elevatedSurface,
    required this.hoverSurface,
    required this.pressedSurface,
    required this.activeSurface,
    required this.activeHoverSurface,
    required this.accent,
    required this.accentSoft,
    required this.accentSolid,
    required this.accentSolidHover,
    required this.accentSolidPressed,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.danger,
    required this.dangerSolid,
    required this.dangerSolidHover,
    required this.dangerSolidPressed,
    required this.dividerSubtle,
  });

  final Color canvasBackground;
  final Color gutterBackground;
  final Color gutterText;
  final Color chromeSurface;
  final Color chromeBorder;
  final Color editorText;
  final Color hintText;
  final Color matchHighlight;
  final Color activeMatchHighlight;
  final Color dirtyBadge;
  final Color readOnlyBadge;
  final SystemUiOverlayStyle overlayStyle;

  final Color sidebarSurface;
  final Color elevatedSurface;
  final Color hoverSurface;
  final Color pressedSurface;
  final Color activeSurface;
  final Color activeHoverSurface;
  final Color accent;
  final Color accentSoft;
  final Color accentSolid;
  final Color accentSolidHover;
  final Color accentSolidPressed;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color danger;
  final Color dangerSolid;
  final Color dangerSolidHover;
  final Color dangerSolidPressed;
  final Color dividerSubtle;

  @override
  EditorPalette copyWith({
    Color? canvasBackground,
    Color? gutterBackground,
    Color? gutterText,
    Color? chromeSurface,
    Color? chromeBorder,
    Color? editorText,
    Color? hintText,
    Color? matchHighlight,
    Color? activeMatchHighlight,
    Color? dirtyBadge,
    Color? readOnlyBadge,
    SystemUiOverlayStyle? overlayStyle,
    Color? sidebarSurface,
    Color? elevatedSurface,
    Color? hoverSurface,
    Color? pressedSurface,
    Color? activeSurface,
    Color? activeHoverSurface,
    Color? accent,
    Color? accentSoft,
    Color? accentSolid,
    Color? accentSolidHover,
    Color? accentSolidPressed,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? danger,
    Color? dangerSolid,
    Color? dangerSolidHover,
    Color? dangerSolidPressed,
    Color? dividerSubtle,
  }) {
    return EditorPalette(
      canvasBackground: canvasBackground ?? this.canvasBackground,
      gutterBackground: gutterBackground ?? this.gutterBackground,
      gutterText: gutterText ?? this.gutterText,
      chromeSurface: chromeSurface ?? this.chromeSurface,
      chromeBorder: chromeBorder ?? this.chromeBorder,
      editorText: editorText ?? this.editorText,
      hintText: hintText ?? this.hintText,
      matchHighlight: matchHighlight ?? this.matchHighlight,
      activeMatchHighlight: activeMatchHighlight ?? this.activeMatchHighlight,
      dirtyBadge: dirtyBadge ?? this.dirtyBadge,
      readOnlyBadge: readOnlyBadge ?? this.readOnlyBadge,
      overlayStyle: overlayStyle ?? this.overlayStyle,
      sidebarSurface: sidebarSurface ?? this.sidebarSurface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      hoverSurface: hoverSurface ?? this.hoverSurface,
      pressedSurface: pressedSurface ?? this.pressedSurface,
      activeSurface: activeSurface ?? this.activeSurface,
      activeHoverSurface: activeHoverSurface ?? this.activeHoverSurface,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentSolid: accentSolid ?? this.accentSolid,
      accentSolidHover: accentSolidHover ?? this.accentSolidHover,
      accentSolidPressed: accentSolidPressed ?? this.accentSolidPressed,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      danger: danger ?? this.danger,
      dangerSolid: dangerSolid ?? this.dangerSolid,
      dangerSolidHover: dangerSolidHover ?? this.dangerSolidHover,
      dangerSolidPressed: dangerSolidPressed ?? this.dangerSolidPressed,
      dividerSubtle: dividerSubtle ?? this.dividerSubtle,
    );
  }

  @override
  EditorPalette lerp(ThemeExtension<EditorPalette>? other, double t) {
    if (other is! EditorPalette) return this;
    return EditorPalette(
      canvasBackground:
          Color.lerp(canvasBackground, other.canvasBackground, t)!,
      gutterBackground:
          Color.lerp(gutterBackground, other.gutterBackground, t)!,
      gutterText: Color.lerp(gutterText, other.gutterText, t)!,
      chromeSurface: Color.lerp(chromeSurface, other.chromeSurface, t)!,
      chromeBorder: Color.lerp(chromeBorder, other.chromeBorder, t)!,
      editorText: Color.lerp(editorText, other.editorText, t)!,
      hintText: Color.lerp(hintText, other.hintText, t)!,
      matchHighlight: Color.lerp(matchHighlight, other.matchHighlight, t)!,
      activeMatchHighlight:
          Color.lerp(activeMatchHighlight, other.activeMatchHighlight, t)!,
      dirtyBadge: Color.lerp(dirtyBadge, other.dirtyBadge, t)!,
      readOnlyBadge: Color.lerp(readOnlyBadge, other.readOnlyBadge, t)!,
      overlayStyle: t < 0.5 ? overlayStyle : other.overlayStyle,
      sidebarSurface: Color.lerp(sidebarSurface, other.sidebarSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      hoverSurface: Color.lerp(hoverSurface, other.hoverSurface, t)!,
      pressedSurface: Color.lerp(pressedSurface, other.pressedSurface, t)!,
      activeSurface: Color.lerp(activeSurface, other.activeSurface, t)!,
      activeHoverSurface:
          Color.lerp(activeHoverSurface, other.activeHoverSurface, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentSolid: Color.lerp(accentSolid, other.accentSolid, t)!,
      accentSolidHover:
          Color.lerp(accentSolidHover, other.accentSolidHover, t)!,
      accentSolidPressed:
          Color.lerp(accentSolidPressed, other.accentSolidPressed, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSolid: Color.lerp(dangerSolid, other.dangerSolid, t)!,
      dangerSolidHover:
          Color.lerp(dangerSolidHover, other.dangerSolidHover, t)!,
      dangerSolidPressed:
          Color.lerp(dangerSolidPressed, other.dangerSolidPressed, t)!,
      dividerSubtle: Color.lerp(dividerSubtle, other.dividerSubtle, t)!,
    );
  }
}

class EditorTheme {
  const EditorTheme._();

  static const String _windowsUiFont = 'MiSans';
  static const List<String> _windowsUiFontFallback = [
    'MiSans VF',
    'Microsoft YaHei UI',
    'Microsoft YaHei',
    'Segoe UI',
    'HarmonyOS Sans SC',
    'Noto Sans SC',
    'PingFang SC',
  ];
  static const String _windowsMonoFont = 'Cascadia Mono';
  static const List<String> _windowsMonoFontFallback = [
    'Consolas',
    'MiSans',
    'Microsoft YaHei UI',
    'Noto Sans SC',
    'monospace',
  ];
  static const String _windowsSerifFont = 'Georgia';
  static const List<String> _windowsSerifFontFallback = [
    'FangSong',
    'SimSun',
    'MiSans',
    'Microsoft YaHei UI',
    'serif',
  ];

  static String? uiFontFamilyFor(TargetPlatform platform) {
    return platform == TargetPlatform.windows ? _windowsUiFont : null;
  }

  static List<String>? uiFontFallbackFor(TargetPlatform platform) {
    return platform == TargetPlatform.windows ? _windowsUiFontFallback : null;
  }

  static String monoFontFamilyFor(TargetPlatform platform) {
    return platform == TargetPlatform.windows ? _windowsMonoFont : 'monospace';
  }

  static List<String>? monoFontFallbackFor(TargetPlatform platform) {
    return platform == TargetPlatform.windows ? _windowsMonoFontFallback : null;
  }

  static String serifFontFamilyFor(TargetPlatform platform) {
    return platform == TargetPlatform.windows ? _windowsSerifFont : 'serif';
  }

  static List<String>? serifFontFallbackFor(TargetPlatform platform) {
    return platform == TargetPlatform.windows ? _windowsSerifFontFallback : null;
  }

  static EditorThemePreset resolveEffectivePreset(
    EditorThemePreset preset,
    Brightness platformBrightness,
  ) {
    if (preset != EditorThemePreset.system) return preset;
    return platformBrightness == Brightness.dark
        ? EditorThemePreset.dark
        : EditorThemePreset.light;
  }

  static EditorPalette paletteFor(
    EditorThemePreset preset,
    Brightness platformBrightness,
  ) {
    final effective = resolveEffectivePreset(preset, platformBrightness);

    switch (effective) {
      case EditorThemePreset.light:
        return const EditorPalette(
          canvasBackground: Color(0xFFFFFFFF),
          gutterBackground: Color(0xFFFAFAFC),
          gutterText: Color(0xFF6E7D95),
          chromeSurface: Color(0xFFF6F7FA),
          chromeBorder: Color(0xFFE2E6EF),
          editorText: Color(0xFF141824),
          hintText: Color(0xFF9AA3B5),
          matchHighlight: Color(0x55FDE047),
          activeMatchHighlight: Color(0xBBFB923C),
          dirtyBadge: Color(0xFFD97706),
          readOnlyBadge: Color(0xFF64748B),
          overlayStyle: SystemUiOverlayStyle.dark,
          sidebarSurface: Color(0xFFF6F7FA),
          elevatedSurface: Color(0xFFFFFFFF),
          hoverSurface: Color(0xFFE8ECF4),
          pressedSurface: Color(0xFFDCE2EE),
          activeSurface: Color(0xFFE4ECFF),
          activeHoverSurface: Color(0xFFD6E2FF),
          accent: Color(0xFF2B59FF),
          accentSoft: Color(0x1A2B59FF),
          accentSolid: Color(0xFF2B59FF),
          accentSolidHover: Color(0xFF1F4BF0),
          accentSolidPressed: Color(0xFF183ED4),
          textPrimary: Color(0xFF141824),
          textSecondary: Color(0xFF334155),
          textMuted: Color(0xFF64748B),
          danger: Color(0xFFE11D48),
          dangerSolid: Color(0xFFE11D48),
          dangerSolidHover: Color(0xFFC8143C),
          dangerSolidPressed: Color(0xFFAD1033),
          dividerSubtle: Color(0xFFECEEF4),
        );
      case EditorThemePreset.sepia:
        return const EditorPalette(
          canvasBackground: Color(0xFFF7F0E0),
          gutterBackground: Color(0xFFF1E8D5),
          gutterText: Color(0xFF7D6B4F),
          chromeSurface: Color(0xFFEFE6D3),
          chromeBorder: Color(0xFFD9CBB0),
          editorText: Color(0xFF2F2417),
          hintText: Color(0xFFA08D70),
          matchHighlight: Color(0x55F59E0B),
          activeMatchHighlight: Color(0xBBEA580C),
          dirtyBadge: Color(0xFFB45309),
          readOnlyBadge: Color(0xFF78664E),
          overlayStyle: SystemUiOverlayStyle.dark,
          sidebarSurface: Color(0xFFEFE6D3),
          elevatedSurface: Color(0xFFFBF6EA),
          hoverSurface: Color(0xFFE3D5B8),
          pressedSurface: Color(0xFFD7C6A2),
          activeSurface: Color(0xFFE6D1AA),
          activeHoverSurface: Color(0xFFDCC294),
          accent: Color(0xFFA15C1B),
          accentSoft: Color(0x1CA15C1B),
          accentSolid: Color(0xFFA15C1B),
          accentSolidHover: Color(0xFF8C4E15),
          accentSolidPressed: Color(0xFF774110),
          textPrimary: Color(0xFF2F2417),
          textSecondary: Color(0xFF54432E),
          textMuted: Color(0xFF7D6B4F),
          danger: Color(0xFFBE123C),
          dangerSolid: Color(0xFFBE123C),
          dangerSolidHover: Color(0xFFA30F32),
          dangerSolidPressed: Color(0xFF8A0B29),
          dividerSubtle: Color(0xFFE5DAC2),
        );
      case EditorThemePreset.dark:
        return const EditorPalette(
          canvasBackground: Color(0xFF141824),
          gutterBackground: Color(0xFF121621),
          gutterText: Color(0xFF7C88A1),
          chromeSurface: Color(0xFF10131C),
          chromeBorder: Color(0xFF283044),
          editorText: Color(0xFFECEFF6),
          hintText: Color(0xFF647089),
          matchHighlight: Color(0x55FACC15),
          activeMatchHighlight: Color(0xAAF97316),
          dirtyBadge: Color(0xFFFBBF24),
          readOnlyBadge: Color(0xFF94A3B8),
          overlayStyle: SystemUiOverlayStyle.light,
          sidebarSurface: Color(0xFF10131C),
          elevatedSurface: Color(0xFF1B2030),
          hoverSurface: Color(0xFF262E44),
          pressedSurface: Color(0xFF303A55),
          activeSurface: Color(0xFF23335C),
          activeHoverSurface: Color(0xFF2B3F70),
          accent: Color(0xFF5B82FF),
          accentSoft: Color(0x245B82FF),
          accentSolid: Color(0xFF3B66F5),
          accentSolidHover: Color(0xFF4D74FA),
          accentSolidPressed: Color(0xFF2E56DF),
          textPrimary: Color(0xFFECEFF6),
          textSecondary: Color(0xFFB4BED4),
          textMuted: Color(0xFF8490A8),
          danger: Color(0xFFFB7185),
          dangerSolid: Color(0xFFDC2646),
          dangerSolidHover: Color(0xFFE83656),
          dangerSolidPressed: Color(0xFFC01C3A),
          dividerSubtle: Color(0xFF1E2436),
        );
      case EditorThemePreset.amoled:
        return const EditorPalette(
          canvasBackground: Color(0xFF000000),
          gutterBackground: Color(0xFF040508),
          gutterText: Color(0xFF78849E),
          chromeSurface: Color(0xFF07080C),
          chromeBorder: Color(0xFF202636),
          editorText: Color(0xFFF2F4F8),
          hintText: Color(0xFF5E687E),
          matchHighlight: Color(0x55FACC15),
          activeMatchHighlight: Color(0xAAF97316),
          dirtyBadge: Color(0xFFFBBF24),
          readOnlyBadge: Color(0xFF94A3B8),
          overlayStyle: SystemUiOverlayStyle.light,
          sidebarSurface: Color(0xFF07080C),
          elevatedSurface: Color(0xFF11141E),
          hoverSurface: Color(0xFF1D2334),
          pressedSurface: Color(0xFF273047),
          activeSurface: Color(0xFF1C2A4D),
          activeHoverSurface: Color(0xFF243663),
          accent: Color(0xFF5B82FF),
          accentSoft: Color(0x285B82FF),
          accentSolid: Color(0xFF3B66F5),
          accentSolidHover: Color(0xFF4D74FA),
          accentSolidPressed: Color(0xFF2E56DF),
          textPrimary: Color(0xFFF2F4F8),
          textSecondary: Color(0xFFB0BAD0),
          textMuted: Color(0xFF818DA6),
          danger: Color(0xFFFB7185),
          dangerSolid: Color(0xFFDC2646),
          dangerSolidHover: Color(0xFFE83656),
          dangerSolidPressed: Color(0xFFC01C3A),
          dividerSubtle: Color(0xFF161B29),
        );
      case EditorThemePreset.system:
        throw StateError('Resolved theme cannot be system');
    }
  }

  static ThemeData build(
    EditorThemePreset preset,
    Brightness platformBrightness, {
    TargetPlatform? targetPlatform,
  }) {
    final effective = resolveEffectivePreset(preset, platformBrightness);
    final brightness =
        (effective == EditorThemePreset.dark ||
                effective == EditorThemePreset.amoled)
            ? Brightness.dark
            : Brightness.light;
    final palette = paletteFor(effective, platformBrightness);
    final platform = targetPlatform ?? defaultTargetPlatform;

    return _buildTheme(
      brightness: brightness,
      palette: palette,
      fontFamily: uiFontFamilyFor(platform),
      fontFamilyFallback: uiFontFallbackFor(platform),
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required EditorPalette palette,
    String? fontFamily,
    List<String>? fontFamilyFallback,
  }) {
    final isDark = brightness == Brightness.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
    );
    final scheme = baseScheme.copyWith(
      primary: palette.accent,
      onPrimary: Colors.white,
      primaryContainer: palette.activeSurface,
      onPrimaryContainer: palette.accent,
      secondaryContainer: palette.accentSoft,
      onSecondaryContainer: palette.textPrimary,
      surface: palette.chromeSurface,
      surfaceContainerLow: palette.canvasBackground,
      surfaceContainerHighest: palette.elevatedSurface,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.textSecondary,
      outline: palette.chromeBorder,
      outlineVariant: palette.dividerSubtle,
      error: palette.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvasBackground,
      dividerColor: palette.chromeBorder,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: palette.hoverSurface,
      focusColor: palette.hoverSurface,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.sidebarSurface,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: palette.overlayStyle.copyWith(
          statusBarColor: Colors.transparent,
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: palette.sidebarSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(18)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.elevatedSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: palette.chromeBorder),
        ),
        textStyle: TextStyle(
          fontSize: 13,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          color: palette.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 420),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? palette.elevatedSurface : const Color(0xFF141824),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isDark ? palette.chromeBorder : const Color(0xFF252C3F),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        textStyle: TextStyle(
          color: const Color(0xFFF8FAFC),
          fontSize: 12,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          fontWeight: FontWeight.w500,
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.all(6),
        radius: const Radius.circular(3),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.dragged)) {
            return palette.textMuted.withValues(alpha: 0.65);
          }
          return palette.textMuted.withValues(alpha: 0.35);
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isDark ? palette.elevatedSurface : const Color(0xFF141824),
        contentTextStyle: TextStyle(
          color: const Color(0xFFF8FAFC),
          fontSize: 13,
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: const Color(0xFF6084FF),
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: isDark ? palette.chromeBorder : const Color(0xFF252C3F),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.dividerSubtle,
        thickness: 1,
        space: 1,
      ),
      extensions: [palette],
    );
  }
}

extension EditorPaletteLookup on BuildContext {
  EditorPalette get editorPalette =>
      Theme.of(this).extension<EditorPalette>()!;
}

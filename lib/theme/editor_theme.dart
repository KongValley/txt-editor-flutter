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
    );
  }
}

class EditorTheme {
  const EditorTheme._();

  static ThemeData build(
    EditorThemePreset preset,
    Brightness platformBrightness,
  ) {
    final effective = switch (preset) {
      EditorThemePreset.system => platformBrightness == Brightness.dark
          ? EditorThemePreset.dark
          : EditorThemePreset.light,
      _ => preset,
    };

    switch (effective) {
      case EditorThemePreset.light:
        return _buildTheme(
          brightness: Brightness.light,
          seedColor: const Color(0xFF1D5FD6),
          palette: const EditorPalette(
            canvasBackground: Color(0xFFFDFDFB),
            gutterBackground: Color(0xFFF6F7F9),
            gutterText: Color(0xFF8B93A1),
            chromeSurface: Color(0xFFF2F4F8),
            chromeBorder: Color(0xFFE0E4EC),
            editorText: Color(0xFF1B1E24),
            hintText: Color(0xFF9AA2B1),
            matchHighlight: Color(0x55FBC02D),
            activeMatchHighlight: Color(0xBBFB8C00),
            dirtyBadge: Color(0xFFD97706),
            readOnlyBadge: Color(0xFF64748B),
            overlayStyle: SystemUiOverlayStyle.dark,
          ),
        );
      case EditorThemePreset.sepia:
        return _buildTheme(
          brightness: Brightness.light,
          seedColor: const Color(0xFF8C5319),
          palette: const EditorPalette(
            canvasBackground: Color(0xFFF5ECD8),
            gutterBackground: Color(0xFFEDE2CA),
            gutterText: Color(0xFF8E7C60),
            chromeSurface: Color(0xFFE9DEC5),
            chromeBorder: Color(0xFFD6C7A9),
            editorText: Color(0xFF3A2D1C),
            hintText: Color(0xFF9C8A6E),
            matchHighlight: Color(0x55D97706),
            activeMatchHighlight: Color(0xBBE65100),
            dirtyBadge: Color(0xFFB45309),
            readOnlyBadge: Color(0xFF78664E),
            overlayStyle: SystemUiOverlayStyle.dark,
          ),
        );
      case EditorThemePreset.dark:
        return _buildTheme(
          brightness: Brightness.dark,
          seedColor: const Color(0xFF6BA4FF),
          palette: const EditorPalette(
            canvasBackground: Color(0xFF15181C),
            gutterBackground: Color(0xFF1A1E24),
            gutterText: Color(0xFF6B7484),
            chromeSurface: Color(0xFF1E232A),
            chromeBorder: Color(0xFF2D3440),
            editorText: Color(0xFFE3E7EE),
            hintText: Color(0xFF6B7484),
            matchHighlight: Color(0x55FFD54F),
            activeMatchHighlight: Color(0xAAF57C00),
            dirtyBadge: Color(0xFFFBBF24),
            readOnlyBadge: Color(0xFF94A3B8),
            overlayStyle: SystemUiOverlayStyle.light,
          ),
        );
      case EditorThemePreset.amoled:
        return _buildTheme(
          brightness: Brightness.dark,
          seedColor: const Color(0xFF6BA4FF),
          palette: const EditorPalette(
            canvasBackground: Color(0xFF000000),
            gutterBackground: Color(0xFF090A0D),
            gutterText: Color(0xFF646C7A),
            chromeSurface: Color(0xFF0E1014),
            chromeBorder: Color(0xFF22262E),
            editorText: Color(0xFFE6EAF0),
            hintText: Color(0xFF5D6573),
            matchHighlight: Color(0x55FFD54F),
            activeMatchHighlight: Color(0xAAF57C00),
            dirtyBadge: Color(0xFFFBBF24),
            readOnlyBadge: Color(0xFF94A3B8),
            overlayStyle: SystemUiOverlayStyle.light,
          ),
        );
      case EditorThemePreset.system:
        throw StateError('Resolved theme cannot be system');
    }
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color seedColor,
    required EditorPalette palette,
  }) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final scheme = baseScheme.copyWith(
      surface: palette.chromeSurface,
      surfaceContainerLow: palette.canvasBackground,
      outlineVariant: palette.chromeBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvasBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.chromeSurface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: palette.overlayStyle.copyWith(
          statusBarColor: Colors.transparent,
        ),
      ),
      dividerColor: palette.chromeBorder,
      extensions: [palette],
    );
  }
}

extension EditorPaletteLookup on BuildContext {
  EditorPalette get editorPalette =>
      Theme.of(this).extension<EditorPalette>()!;
}

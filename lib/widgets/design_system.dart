import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/editor_settings.dart';
import '../theme/editor_theme.dart';

bool isDesktopUi(BuildContext context) {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux)) {
    return true;
  }
  return MediaQuery.sizeOf(context).width >= 720;
}

class BrandLogoMark extends StatelessWidget {
  const BrandLogoMark({
    super.key,
    this.size = 22,
    this.tile = true,
  });

  final double size;
  final bool tile;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrandLogoPainter(tile: tile, isDark: isDark),
      ),
    );
  }
}

class _BrandLogoPainter extends CustomPainter {
  _BrandLogoPainter({
    required this.tile,
    required this.isDark,
  });

  final bool tile;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 256.0;
    canvas.save();
    canvas.scale(s, s);

    if (tile) {
      final tileRect = RRect.fromLTRBR(0, 0, 256, 256, const Radius.circular(58));
      final bgPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B233A), Color(0xFF0D111D)],
        ).createShader(const Rect.fromLTWH(20, 16, 216, 224));
      canvas.drawRRect(tileRect, bgPaint);

      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = Colors.white.withValues(alpha: 0.14);
      canvas.drawRRect(
        RRect.fromLTRBR(2, 2, 254, 254, const Radius.circular(56)),
        rimPaint,
      );
    }

    final scale = tile ? 0.74 : 1.0;
    final dx = tile ? 31.1 : 0.0;
    final dy = tile ? 31.3 : 0.0;
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final leftT = Path()
      ..moveTo(118, 48)
      ..lineTo(34, 48)
      ..lineTo(34, 92)
      ..lineTo(56, 92)
      ..cubicTo(56, 80, 64, 76, 76, 76)
      ..lineTo(86, 76)
      ..cubicTo(95, 76, 99, 81, 99, 90)
      ..lineTo(99, 168)
      ..cubicTo(99, 180, 92, 188, 80, 188)
      ..lineTo(72, 188)
      ..lineTo(72, 208)
      ..lineTo(118, 208)
      ..close();

    final rightPage = Path()
      ..moveTo(118, 24)
      ..lineTo(200, 24)
      ..arcToPoint(
        const Offset(228, 52),
        radius: const Radius.circular(28),
        clockwise: true,
      )
      ..lineTo(228, 204)
      ..arcToPoint(
        const Offset(200, 232),
        radius: const Radius.circular(28),
        clockwise: true,
      )
      ..lineTo(118, 232)
      ..lineTo(118, 208)
      ..lineTo(164, 208)
      ..lineTo(164, 188)
      ..lineTo(156, 188)
      ..cubicTo(144, 188, 137, 180, 137, 168)
      ..lineTo(137, 90)
      ..cubicTo(137, 81, 141, 76, 150, 76)
      ..lineTo(160, 76)
      ..cubicTo(172, 76, 180, 80, 180, 92)
      ..lineTo(202, 92)
      ..lineTo(202, 48)
      ..lineTo(118, 48)
      ..close();

    final leftPaint = Paint()
      ..color = tile
          ? Colors.white
          : (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF141824));
    canvas.drawPath(leftT, leftPaint);

    final rightPaint = Paint();
    if (tile) {
      rightPaint.shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF6084FF),
          Color(0xFF2B59FF),
          Color(0xFF06B6D4),
        ],
        stops: [0.0, 0.52, 1.0],
      ).createShader(const Rect.fromLTWH(118, 24, 110, 208));
    } else {
      rightPaint.color =
          isDark ? const Color(0xFF5B82FF) : const Color(0xFF2B59FF);
    }
    canvas.drawPath(rightPage, rightPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BrandLogoPainter oldDelegate) {
    return oldDelegate.tile != tile || oldDelegate.isDark != isDark;
  }
}

class _ResetNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

abstract final class AppInteractionGuard {
  static final _ResetNotifier _notifier = _ResetNotifier();

  static void addListener(VoidCallback listener) {
    _notifier.addListener(listener);
  }

  static void removeListener(VoidCallback listener) {
    _notifier.removeListener(listener);
  }

  static void resetAll() {
    _notifier.trigger();
  }
}

class AppInteractiveSurface extends StatefulWidget {
  const AppInteractiveSurface({
    super.key,
    required this.builder,
    this.onTap,
    this.enabled = true,
    this.tooltip,
    this.cursor,
    this.canRequestFocus = false,
    this.semanticLabel,
    this.isButton = true,
    this.selected,
    this.toggled,
  });

  final Widget Function(
    BuildContext context,
    bool hovered,
    bool pressed,
    double hoverT,
  ) builder;
  final VoidCallback? onTap;
  final bool enabled;
  final String? tooltip;
  final MouseCursor? cursor;
  final bool canRequestFocus;
  final String? semanticLabel;
  final bool isButton;
  final bool? selected;
  final bool? toggled;

  @override
  State<AppInteractiveSurface> createState() => _AppInteractiveSurfaceState();
}

class _AppInteractiveSurfaceState extends State<AppInteractiveSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hoverController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 95),
    reverseDuration: const Duration(milliseconds: 110),
  );

  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _effectiveEnabled => widget.enabled && widget.onTap != null;

  @override
  void initState() {
    super.initState();
    AppInteractionGuard.addListener(_handleGlobalReset);
  }

  @override
  void didUpdateWidget(covariant AppInteractiveSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_effectiveEnabled &&
        (_hovered || _pressed || _focused || _hoverController.value != 0.0)) {
      _hovered = false;
      _pressed = false;
      _focused = false;
      _hoverController.value = 0.0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null &&
        !route.isCurrent &&
        (_hovered || _pressed || _focused || _hoverController.value != 0.0)) {
      _hovered = false;
      _pressed = false;
      _focused = false;
      _hoverController.value = 0.0;
    }
  }

  @override
  void dispose() {
    AppInteractionGuard.removeListener(_handleGlobalReset);
    _hoverController.dispose();
    super.dispose();
  }

  void _handleGlobalReset() {
    if (!mounted) return;
    if (_hovered || _pressed || _focused || _hoverController.value != 0.0) {
      setState(() {
        _hovered = false;
        _pressed = false;
        _focused = false;
      });
      _hoverController.value = 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final interactive = _effectiveEnabled;
    final gestureSurface = MouseRegion(
      cursor: widget.cursor ??
          (interactive ? SystemMouseCursors.click : MouseCursor.defer),
      onEnter: (_) {
        if (!interactive) return;
        if (!_hovered) {
          setState(() => _hovered = true);
        }
        _hoverController.forward();
      },
      onExit: (_) {
        if (_hovered || _pressed) {
          setState(() {
            _hovered = false;
            _pressed = false;
          });
        }
        _hoverController.reverse();
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: interactive
            ? (_) {
                if (!_pressed) {
                  setState(() => _pressed = true);
                }
              }
            : null,
        onTapUp: interactive
            ? (_) {
                if (_pressed) {
                  setState(() => _pressed = false);
                }
              }
            : null,
        onTapCancel: interactive
            ? () {
                if (_pressed) {
                  setState(() => _pressed = false);
                }
              }
            : null,
        onTap: interactive ? widget.onTap : null,
        child: AnimatedBuilder(
          animation: _hoverController,
          builder: (context, _) {
            final animatedHover = interactive
                ? Curves.easeOutCubic.transform(_hoverController.value)
                : 0.0;
            final hoverT = interactive && _focused
                ? math.max(animatedHover, 1.0)
                : animatedHover;
            return widget.builder(
              context,
              interactive && _hovered,
              interactive && _pressed,
              hoverT,
            );
          },
        ),
      ),
    );

    final focusWrapped = widget.canRequestFocus
        ? FocusableActionDetector(
            enabled: interactive,
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            },
            actions: <Type, Action<Intent>>{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) {
                  if (interactive) {
                    widget.onTap?.call();
                  }
                  return null;
                },
              ),
            },
            onShowFocusHighlight: (focused) {
              if (_focused != focused) {
                setState(() => _focused = focused);
              }
            },
            child: gestureSurface,
          )
        : gestureSurface;

    final semanticChild = Semantics(
      container: true,
      button: widget.isButton,
      enabled: interactive,
      selected: widget.selected,
      toggled: widget.toggled,
      label: widget.semanticLabel,
      child: focusWrapped,
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      return Tooltip(message: widget.tooltip!, child: semanticChild);
    }
    return semanticChild;
  }
}

class AppMoreTrigger extends StatefulWidget {
  const AppMoreTrigger({
    super.key,
    this.isOpen = false,
    this.size = 30,
    this.iconSize = 18,
    this.borderRadius = 7,
  });

  final bool isOpen;
  final double size;
  final double iconSize;
  final double borderRadius;

  @override
  State<AppMoreTrigger> createState() => _AppMoreTriggerState();
}

class _AppMoreTriggerState extends State<AppMoreTrigger>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hoverController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 95),
    reverseDuration: const Duration(milliseconds: 110),
  );

  bool _hovered = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    AppInteractionGuard.addListener(_handleGlobalReset);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null &&
        !route.isCurrent &&
        (_hovered || _pressed || _hoverController.value != 0.0)) {
      _hovered = false;
      _pressed = false;
      _hoverController.value = 0.0;
    }
  }

  @override
  void dispose() {
    AppInteractionGuard.removeListener(_handleGlobalReset);
    _hoverController.dispose();
    super.dispose();
  }

  void _handleGlobalReset() {
    if (!mounted) return;
    if (_hovered || _pressed || _hoverController.value != 0.0) {
      setState(() {
        _hovered = false;
        _pressed = false;
      });
      _hoverController.value = 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
        _hoverController.forward();
      },
      onExit: (_) {
        if (_hovered || _pressed) {
          setState(() {
            _hovered = false;
            _pressed = false;
          });
        }
        _hoverController.reverse();
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (!_pressed) setState(() => _pressed = true);
        },
        onPointerUp: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        onPointerCancel: (_) {
          if (_pressed) setState(() => _pressed = false);
        },
        child: AnimatedBuilder(
          animation: _hoverController,
          builder: (context, _) {
            final palette = context.editorPalette;
            final t = Curves.easeOutCubic.transform(_hoverController.value);

            final Color bg;
            final Color iconColor;
            if (widget.isOpen) {
              bg = _pressed
                  ? palette.pressedSurface
                  : Color.lerp(
                      palette.activeSurface,
                      palette.activeHoverSurface,
                      t,
                    )!;
              iconColor = palette.accent;
            } else {
              bg = _pressed
                  ? palette.pressedSurface
                  : Color.lerp(
                      palette.hoverSurface.withValues(alpha: 0.0),
                      palette.hoverSurface,
                      t,
                    )!;
              iconColor = _pressed
                  ? palette.textPrimary
                  : Color.lerp(palette.textSecondary, palette.textPrimary, t)!;
            }

            return Container(
              width: widget.size,
              height: widget.size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(widget.borderRadius),
              ),
              child: Icon(
                Icons.more_horiz_rounded,
                size: widget.iconSize,
                color: iconColor,
              ),
            );
          },
        ),
      ),
    );
  }
}

class AppHoverButton extends StatelessWidget {
  const AppHoverButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.tooltip,
    this.isAccent = false,
    this.isActive = false,
    this.compact = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final String? tooltip;
  final bool isAccent;
  final bool isActive;
  final bool compact;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final effectiveEnabled = enabled && onTap != null;

    return AppInteractiveSurface(
      enabled: effectiveEnabled,
      selected: isActive || isAccent,
      onTap: onTap,
      tooltip: tooltip,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        final Color bg;
        final Color border;
        final Color fg;

        if (!effectiveEnabled) {
          bg = palette.hoverSurface.withValues(alpha: 0.0);
          border = palette.chromeBorder.withValues(alpha: 0.0);
          fg = palette.textMuted.withValues(alpha: 0.55);
        } else if (isAccent) {
          final idleBg = palette.accentSoft;
          final hoverBg =
              palette.accent.withValues(alpha: isDark ? 0.28 : 0.18);
          final pressBg =
              palette.accent.withValues(alpha: isDark ? 0.36 : 0.25);
          bg = pressed ? pressBg : Color.lerp(idleBg, hoverBg, t)!;

          final idleBorder = palette.accent.withValues(alpha: 0.24);
          final hoverBorder = palette.accent.withValues(alpha: 0.44);
          final pressBorder = palette.accent.withValues(alpha: 0.60);
          border = pressed
              ? pressBorder
              : Color.lerp(idleBorder, hoverBorder, t)!;
          fg = palette.accent;
        } else if (isActive) {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.activeSurface,
                  palette.activeHoverSurface,
                  t,
                )!;
          border = Color.lerp(
            palette.accent.withValues(alpha: 0.28),
            palette.accent.withValues(alpha: 0.45),
            pressed ? 1.0 : t,
          )!;
          fg = palette.accent;
        } else {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.hoverSurface.withValues(alpha: 0.0),
                  palette.hoverSurface,
                  t,
                )!;
          border = pressed
              ? palette.chromeBorder
              : Color.lerp(
                  palette.chromeBorder.withValues(alpha: 0.0),
                  palette.chromeBorder,
                  t,
                )!;
          fg = pressed
              ? palette.textPrimary
              : Color.lerp(palette.textSecondary, palette.textPrimary, t)!;
        }

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 7 : 9,
            vertical: compact ? 4 : 5,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.15,
                  fontWeight: isAccent ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AppIconAction extends StatelessWidget {
  const AppIconAction({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 30,
    this.iconSize = 17,
    this.enabled = true,
    this.isActive = false,
    this.activeColor,
    this.dangerHover = false,
    this.borderRadius = 7,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final bool enabled;
  final bool isActive;
  final Color? activeColor;
  final bool dangerHover;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final effectiveEnabled = enabled && onTap != null;

    return AppInteractiveSurface(
      enabled: effectiveEnabled,
      selected: isActive,
      onTap: onTap,
      tooltip: tooltip,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;
        final accentColor = activeColor ?? palette.accent;

        final Color bg;
        final Color iconColor;

        if (!effectiveEnabled) {
          bg = palette.hoverSurface.withValues(alpha: 0.0);
          iconColor = palette.textMuted.withValues(alpha: 0.4);
        } else if (isActive) {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.activeSurface,
                  palette.activeHoverSurface,
                  t,
                )!;
          iconColor = accentColor;
        } else if (dangerHover) {
          final baseIcon = activeColor ?? palette.textSecondary;
          bg = pressed
              ? palette.dangerSolidPressed
              : Color.lerp(
                  palette.dangerSolid.withValues(alpha: 0.0),
                  palette.dangerSolid,
                  t,
                )!;
          iconColor =
              pressed ? Colors.white : Color.lerp(baseIcon, Colors.white, t)!;
        } else {
          final baseIcon = activeColor ?? palette.textSecondary;
          final hoverIcon = activeColor ?? palette.textPrimary;
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.hoverSurface.withValues(alpha: 0.0),
                  palette.hoverSurface,
                  t,
                )!;
          iconColor =
              pressed ? hoverIcon : Color.lerp(baseIcon, hoverIcon, t)!;
        }

        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          child: Icon(icon, size: iconSize, color: iconColor),
        );
      },
    );
  }
}

class AppPillSegmentOption<T> {
  const AppPillSegmentOption({
    required this.value,
    required this.label,
    this.icon,
    this.tooltip,
    this.enabled = true,
  });

  final T value;
  final String label;
  final IconData? icon;
  final String? tooltip;
  final bool enabled;
}

class AppPillSegment<T> extends StatelessWidget {
  const AppPillSegment({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.compact = false,
    this.expand = false,
  });

  final List<AppPillSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool compact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.sidebarSurface,
        borderRadius: BorderRadius.circular(compact ? 8 : 10),
        border: Border.all(color: palette.chromeBorder),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: options.map((option) {
          final item = _AppPillSegmentItem<T>(
            option: option,
            isSelected: option.value == selected,
            compact: compact,
            onSelected: onSelected,
          );
          return expand ? Expanded(child: item) : item;
        }).toList(),
      ),
    );
  }
}

class _AppPillSegmentItem<T> extends StatelessWidget {
  const _AppPillSegmentItem({
    required this.option,
    required this.isSelected,
    required this.compact,
    required this.onSelected,
  });

  final AppPillSegmentOption<T> option;
  final bool isSelected;
  final bool compact;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return AppInteractiveSurface(
      enabled: option.enabled,
      selected: isSelected,
      onTap: option.enabled ? () => onSelected(option.value) : null,
      tooltip: option.tooltip,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        final Color bg;
        final Color border;
        final Color iconColor;
        final Color textColor;

        if (!option.enabled) {
          bg = palette.hoverSurface.withValues(alpha: 0.0);
          border = palette.chromeBorder.withValues(alpha: 0.0);
          iconColor = palette.textMuted.withValues(alpha: 0.45);
          textColor = palette.textMuted.withValues(alpha: 0.45);
        } else if (isSelected) {
          bg = pressed ? palette.hoverSurface : palette.elevatedSurface;
          border = Color.lerp(
            palette.chromeBorder,
            palette.accent.withValues(alpha: 0.35),
            pressed ? 1.0 : t,
          )!;
          iconColor = palette.accent;
          textColor = palette.textPrimary;
        } else {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.hoverSurface.withValues(alpha: 0.0),
                  palette.hoverSurface,
                  t,
                )!;
          border = palette.chromeBorder.withValues(alpha: 0.0);
          iconColor = pressed
              ? palette.textPrimary
              : Color.lerp(palette.textSecondary, palette.textPrimary, t)!;
          textColor = pressed
              ? palette.textPrimary
              : Color.lerp(palette.textSecondary, palette.textPrimary, t)!;
        }

        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 4 : 7,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(compact ? 6 : 7),
            border: Border.all(color: border),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (option.icon != null) ...[
                Icon(
                  option.icon,
                  size: compact ? 13.5 : 15,
                  color: iconColor,
                ),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 12 : 13,
                    fontWeight: compact
                        ? FontWeight.w600
                        : (isSelected ? FontWeight.w600 : FontWeight.w500),
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AppOptionPill extends StatelessWidget {
  const AppOptionPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.tooltip,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return AppInteractiveSurface(
      selected: selected,
      onTap: onTap,
      tooltip: tooltip,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;

        final Color bg;
        final Color border;
        final Color fg;

        if (selected) {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.activeSurface,
                  palette.activeHoverSurface,
                  t,
                )!;
          border = Color.lerp(
            palette.accent.withValues(alpha: 0.50),
            palette.accent.withValues(alpha: 0.72),
            pressed ? 1.0 : t,
          )!;
          fg = palette.accent;
        } else {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(palette.sidebarSurface, palette.hoverSurface, t)!;
          border = Color.lerp(
            palette.chromeBorder,
            palette.textMuted.withValues(alpha: 0.45),
            pressed ? 1.0 : t,
          )!;
          fg = palette.textPrimary;
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 14, color: palette.accent),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ThemeSwatchCard extends StatelessWidget {
  const ThemeSwatchCard({
    super.key,
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final EditorThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final preview = EditorTheme.paletteFor(preset, platformBrightness);

    return AppInteractiveSurface(
      selected: selected,
      onTap: onTap,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;

        final Color bg;
        final Color border;
        if (selected) {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(
                  palette.activeSurface,
                  palette.activeHoverSurface,
                  t,
                )!;
          border = palette.accent;
        } else {
          bg = pressed
              ? palette.pressedSurface
              : Color.lerp(palette.sidebarSurface, palette.hoverSurface, t)!;
          border = Color.lerp(
            palette.chromeBorder,
            palette.textMuted.withValues(alpha: 0.50),
            pressed ? 1.0 : t,
          )!;
        }

        return Container(
          width: 88,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 30,
                decoration: BoxDecoration(
                  color: preview.canvasBackground,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: preview.chromeBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 18,
                      decoration: BoxDecoration(
                        color: preview.sidebarSurface,
                        borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(5),
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: preview.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 3,
                              width: 28,
                              decoration: BoxDecoration(
                                color:
                                    preview.textPrimary.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 3,
                              width: 18,
                              decoration: BoxDecoration(
                                color:
                                    preview.textMuted.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Text(
                preset.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? palette.accent : palette.textPrimary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AppToggleSwitch extends StatelessWidget {
  const AppToggleSwitch({
    super.key,
    required this.value,
    this.onChanged,
    this.interactive = true,
    this.externalHoverT = 0.0,
    this.externalPressed = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool interactive;
  final double externalHoverT;
  final bool externalPressed;

  Widget _buildTrack(BuildContext context, bool pressed, double t) {
    final palette = context.editorPalette;

    final Color trackColor;
    final Color borderColor;
    if (value) {
      trackColor = pressed
          ? palette.accentSolidPressed
          : Color.lerp(palette.accentSolid, palette.accentSolidHover, t)!;
      borderColor = trackColor;
    } else {
      trackColor = pressed
          ? palette.pressedSurface
          : Color.lerp(
              palette.chromeBorder.withValues(alpha: 0.75),
              palette.hoverSurface,
              t,
            )!;
      borderColor = Color.lerp(
        palette.chromeBorder,
        palette.textMuted.withValues(alpha: 0.50),
        pressed ? 1.0 : t,
      )!;
    }

    return Container(
      width: 38,
      height: 22,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: borderColor),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 15,
          height: 15,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x28000000),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!interactive) {
      return _buildTrack(context, externalPressed, externalHoverT);
    }

    return AppInteractiveSurface(
      isButton: false,
      toggled: value,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      builder: (context, hovered, pressed, t) => _buildTrack(context, pressed, t),
    );
  }
}

class AppSectionGroup extends StatelessWidget {
  const AppSectionGroup({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i < children.length - 1) {
        items.add(
          Divider(
            height: 1,
            thickness: 1,
            color: palette.dividerSubtle,
            indent: 14,
            endIndent: 14,
          ),
        );
      }
    }
    return Container(
      decoration: BoxDecoration(
        color: palette.sidebarSurface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.chromeBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: items,
      ),
    );
  }
}

class AppToggleRow extends StatelessWidget {
  const AppToggleRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppInteractiveSurface(
      isButton: false,
      toggled: value,
      onTap: () => onChanged(!value),
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;
        final bg = pressed
            ? palette.pressedSurface
            : Color.lerp(
                palette.hoverSurface.withValues(alpha: 0.0),
                palette.hoverSurface,
                t,
              )!;

        return Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: palette.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AppToggleSwitch(
                value: value,
                interactive: false,
                externalHoverT: t,
                externalPressed: pressed,
              ),
            ],
          ),
        );
      },
    );
  }
}

class AppSliderControl extends StatelessWidget {
  const AppSliderControl({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: palette.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.activeSurface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  valueLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: palette.accent,
              inactiveTrackColor: palette.chromeBorder,
              thumbColor: palette.accent,
              overlayColor: palette.accent.withValues(alpha: 0.14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              tickMarkShape: SliderTickMarkShape.noTickMark,
            ),
            child: Slider(
              min: min,
              max: max,
              divisions: divisions,
              value: value,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class AppSectionLabel extends StatelessWidget {
  const AppSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7, left: 2),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: palette.textMuted,
        ),
      ),
    );
  }
}

Future<T?> showAppPanel<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  if (isDesktopUi(context)) {
    return showDialog<T>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.86,
          ),
          child: builder(ctx),
        ),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: builder,
  );
}

class AppPanelScaffold extends StatelessWidget {
  const AppPanelScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.icon,
    this.footer,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    final desktop = isDesktopUi(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxBodyHeight = MediaQuery.sizeOf(context).height * (desktop ? 0.64 : 0.62);

    return Container(
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: desktop
            ? BorderRadius.circular(14)
            : const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: palette.chromeBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.14),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!desktop)
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 2),
                  decoration: BoxDecoration(
                    color: palette.chromeBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(18, desktop ? 14 : 10, 12, 12),
              child: Row(
                children: [
                  if (icon != null) ...[
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: palette.activeSurface,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Icon(icon, size: 16, color: palette.accent),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  AppIconAction(
                    icon: Icons.close_rounded,
                    tooltip: '关闭',
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.dividerSubtle),
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxBodyHeight),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                  child: body,
                ),
              ),
            ),
            if (footer != null)
              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                decoration: BoxDecoration(
                  color: palette.sidebarSurface.withValues(alpha: 0.6),
                  borderRadius: desktop
                      ? const BorderRadius.vertical(bottom: Radius.circular(13))
                      : BorderRadius.zero,
                  border: Border(top: BorderSide(color: palette.dividerSubtle)),
                ),
                child: footer!,
              ),
          ],
        ),
      ),
    );
  }
}

class AppInputField extends StatelessWidget {
  const AppInputField({
    super.key,
    required this.controller,
    this.focusNode,
    this.autofocus = false,
    this.hintText,
    this.labelText,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.suffix,
    this.prefixIcon,
    this.compact = false,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? hintText;
  final String? labelText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;
  final IconData? prefixIcon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textAlignVertical: TextAlignVertical.center,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: TextStyle(fontSize: compact ? 13 : 14, color: palette.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: palette.canvasBackground,
        labelText: labelText,
        labelStyle: TextStyle(fontSize: 13, color: palette.textMuted),
        hintText: hintText,
        hintStyle: TextStyle(fontSize: compact ? 13 : 14, color: palette.hintText),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 16, color: palette.textMuted)
            : null,
        prefixIconConstraints:
            const BoxConstraints(minWidth: 34, minHeight: 32),
        suffixIcon: suffix != null
            ? Center(
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: suffix,
              )
            : null,
        suffixIconConstraints:
            const BoxConstraints(minWidth: 30, minHeight: 30),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 11,
          vertical: compact ? 8 : 10,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: palette.chromeBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: palette.accent, width: 1.5),
        ),
      ),
    );
  }
}

class AppDialogFrame extends StatelessWidget {
  const AppDialogFrame({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.icon,
    this.maxWidth = 420,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;
  final IconData? icon;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: palette.elevatedSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.chromeBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.16),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: palette.activeSurface,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Icon(icon, size: 16, color: palette.accent),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 16),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: palette.textSecondary,
                    ),
                    child: content,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: BoxDecoration(
                  color: palette.sidebarSurface.withValues(alpha: 0.6),
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(13)),
                  border: Border(top: BorderSide(color: palette.dividerSubtle)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool destructive;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final effectiveEnabled = onPressed != null;

    return AppInteractiveSurface(
      enabled: effectiveEnabled,
      canRequestFocus: true,
      onTap: onPressed,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;

        final Color bg;
        final Color border;
        final Color fg;

        if (!effectiveEnabled) {
          bg = palette.hoverSurface;
          border = palette.chromeBorder;
          fg = palette.textMuted.withValues(alpha: 0.7);
        } else {
          final idleBg =
              destructive ? palette.dangerSolid : palette.accentSolid;
          final hoverBg = destructive
              ? palette.dangerSolidHover
              : palette.accentSolidHover;
          final pressBg = destructive
              ? palette.dangerSolidPressed
              : palette.accentSolidPressed;
          bg = pressed ? pressBg : Color.lerp(idleBg, hoverBg, t)!;
          border = bg;
          fg = Colors.white;
        }

        return Container(
          width: fullWidth ? double.infinity : null,
          padding: EdgeInsets.symmetric(
            horizontal: fullWidth ? 18 : 16,
            vertical: fullWidth ? 12 : 9.5,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AppGhostButton extends StatelessWidget {
  const AppGhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.destructive = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final effectiveEnabled = onPressed != null;

    return AppInteractiveSurface(
      enabled: effectiveEnabled,
      canRequestFocus: true,
      onTap: onPressed,
      builder: (context, hovered, pressed, t) {
        final palette = context.editorPalette;
        final hoverBase = destructive
            ? palette.danger.withValues(alpha: 0.12)
            : palette.hoverSurface;
        final pressBase = destructive
            ? palette.danger.withValues(alpha: 0.20)
            : palette.pressedSurface;
        final idleBg = hoverBase.withValues(alpha: 0.0);

        final bg = !effectiveEnabled
            ? idleBg
            : (pressed ? pressBase : Color.lerp(idleBg, hoverBase, t)!);
        final fg = !effectiveEnabled
            ? palette.textMuted.withValues(alpha: 0.55)
            : (destructive
                ? palette.danger
                : (pressed
                    ? palette.textPrimary
                    : Color.lerp(
                        palette.textSecondary,
                        palette.textPrimary,
                        t,
                      )!));

        return Container(
          padding: compact
              ? const EdgeInsets.symmetric(horizontal: 9, vertical: 5)
              : const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(compact ? 7 : 8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
          ),
        );
      },
    );
  }
}

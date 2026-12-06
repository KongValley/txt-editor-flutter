import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../models/editor_settings.dart';
import '../services/text_analysis_service.dart';
import '../theme/editor_theme.dart';

class EditorCanvas extends StatefulWidget {
  const EditorCanvas({
    super.key,
    required this.controller,
    required this.focusNode,
  });

  final EditorController controller;
  final FocusNode focusNode;

  @override
  State<EditorCanvas> createState() => _EditorCanvasState();
}

class _EditorCanvasState extends State<EditorCanvas> {
  static const double _topBottomPadding = 14.0;
  static const double _horizontalPadding = 12.0;
  static const int _wrappedGutterMaxChars = 60000;

  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();
  StreamSubscription<int>? _scrollSub;

  String _cachedText = '';
  double _cachedWidth = -1;
  double _cachedFontSize = -1;
  double _cachedLineHeight = -1;
  EditorFontFamily? _cachedFontFamily;
  bool _cachedWordWrap = true;
  bool _cachedShowLineNumbers = true;
  TextScaler _cachedTextScaler = TextScaler.noScaling;

  List<double> _lineTops = const [0.0];
  double _measuredLineHeightPx = 24.0;
  double _unwrappedMaxLineWidth = 0.0;
  double _totalContentHeight = 200.0;

  @override
  void initState() {
    super.initState();
    _scrollSub = widget.controller.scrollToOffsetRequests.listen(_scrollToOffset);
  }

  @override
  void didUpdateWidget(covariant EditorCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _scrollSub?.cancel();
      _scrollSub =
          widget.controller.scrollToOffsetRequests.listen(_scrollToOffset);
    }
  }

  @override
  void dispose() {
    _scrollSub?.cancel();
    _verticalController.dispose();
    _horizontalController.dispose();
    super.dispose();
  }

  void _scrollToOffset(int offset) {
    if (!mounted || !_verticalController.hasClients) return;
    final text = widget.controller.textController.text;
    final clampedOffset = offset.clamp(0, text.length);

    double targetY;
    if (text.length <= _wrappedGutterMaxChars && _cachedWidth > 0) {
      final style = _buildTextStyle(context, widget.controller.settings);
      final strut = _buildStrutStyle(widget.controller.settings);
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        strutStyle: strut,
      )..layout(
          maxWidth: widget.controller.settings.wordWrap
              ? math.max(100.0, _cachedWidth)
              : double.infinity,
        );
      final caretOffset = painter.getOffsetForCaret(
        TextPosition(offset: clampedOffset),
        Rect.zero,
      );
      targetY = _topBottomPadding + caretOffset.dy;
      painter.dispose();
    } else {
      final line = TextAnalysisService.computeCursorPosition(
        text,
        clampedOffset,
      ).line;
      targetY = _topBottomPadding + (line - 1) * _measuredLineHeightPx;
    }

    final viewportHeight = _verticalController.position.viewportDimension;
    final maxScroll = _verticalController.position.maxScrollExtent;
    final desired = (targetY - viewportHeight * 0.3).clamp(0.0, maxScroll);
    _verticalController.animateTo(
      desired,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  TextStyle _buildTextStyle(BuildContext context, EditorSettings settings) {
    final palette = context.editorPalette;
    return TextStyle(
      fontSize: settings.fontSize,
      height: settings.lineHeight,
      fontFamily: settings.fontFamily.fontFamily,
      color: palette.editorText,
    );
  }

  StrutStyle _buildStrutStyle(EditorSettings settings) {
    return StrutStyle(
      fontSize: settings.fontSize,
      height: settings.lineHeight,
      fontFamily: settings.fontFamily.fontFamily,
      forceStrutHeight: true,
    );
  }

  void _ensureLayoutMetrics({
    required BuildContext context,
    required EditorSettings settings,
    required double textAreaWidth,
  }) {
    final text = widget.controller.textController.text;
    final scaler = MediaQuery.textScalerOf(context);
    final innerWidth = math.max(120.0, textAreaWidth - _horizontalPadding * 2);

    final unchanged = _cachedText == text &&
        (_cachedWidth - innerWidth).abs() < 0.5 &&
        _cachedFontSize == settings.fontSize &&
        _cachedLineHeight == settings.lineHeight &&
        _cachedFontFamily == settings.fontFamily &&
        _cachedWordWrap == settings.wordWrap &&
        _cachedShowLineNumbers == settings.showLineNumbers &&
        _cachedTextScaler == scaler;

    if (unchanged) return;

    _cachedText = text;
    _cachedWidth = innerWidth;
    _cachedFontSize = settings.fontSize;
    _cachedLineHeight = settings.lineHeight;
    _cachedFontFamily = settings.fontFamily;
    _cachedWordWrap = settings.wordWrap;
    _cachedShowLineNumbers = settings.showLineNumbers;
    _cachedTextScaler = scaler;

    final style = _buildTextStyle(context, settings);
    final strut = _buildStrutStyle(settings);

    // Measure single-line height using engine metrics.
    final probe = TextPainter(
      text: TextSpan(text: '测试Ag', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      strutStyle: strut,
    )..layout();
    final metrics = probe.computeLineMetrics();
    _measuredLineHeightPx = metrics.isNotEmpty
        ? metrics.first.height
        : settings.fontSize * settings.lineHeight;
    probe.dispose();

    final lineOffsets = TextAnalysisService.computeLineStartOffsets(text);

    if (!settings.wordWrap) {
      // Unwrapped mode: O(1) Y coordinates per line + measure longest line width.
      _lineTops = List<double>.generate(
        lineOffsets.length,
        (index) => index * _measuredLineHeightPx,
        growable: false,
      );
      _totalContentHeight =
          _topBottomPadding * 2 + lineOffsets.length * _measuredLineHeightPx;

      // Estimate or measure max line width safely.
      if (text.length <= 120000) {
        final fullPainter = TextPainter(
          text: TextSpan(text: text.isEmpty ? ' ' : text, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          strutStyle: strut,
        )..layout();
        _unwrappedMaxLineWidth = fullPainter.width;
        fullPainter.dispose();
      } else {
        var maxChars = 0;
        for (var i = 0; i < lineOffsets.length; i++) {
          final start = lineOffsets[i];
          final end = i + 1 < lineOffsets.length
              ? lineOffsets[i + 1] - 1
              : text.length;
          if (end - start > maxChars) {
            maxChars = end - start;
          }
        }
        _unwrappedMaxLineWidth = maxChars * settings.fontSize * 0.9;
      }
      return;
    }

    // Wrapped mode: compute exact caret Y for each logical line when text is bounded.
    if (settings.showLineNumbers && text.length <= _wrappedGutterMaxChars) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        strutStyle: strut,
      )..layout(maxWidth: innerWidth);

      final tops = List<double>.filled(lineOffsets.length, 0.0);
      for (var i = 0; i < lineOffsets.length; i++) {
        final offset = lineOffsets[i];
        final caret = painter.getOffsetForCaret(
          TextPosition(offset: offset),
          Rect.zero,
        );
        tops[i] = caret.dy;
      }
      _lineTops = tops;
      _totalContentHeight =
          math.max(painter.height, _measuredLineHeightPx) + _topBottomPadding * 2;
      painter.dispose();
    } else {
      _lineTops = const [];
      _totalContentHeight = 0;
    }
  }

  double _gutterWidthForLineCount(int lineCount, double fontSize) {
    final digits = math.max(2, lineCount.toString().length);
    return 14.0 + digits * (fontSize * 0.56);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final palette = context.editorPalette;

    return AnimatedBuilder(
      animation: Listenable.merge([controller, controller.textController]),
      builder: (context, _) {
        final settings = controller.settings;
        final isReadMode = controller.isReadMode;
        final lineCount = controller.lineCount;

        // Sync highlight colors onto SearchHighlightTextController.
        controller.textController.matchBackgroundColor = palette.matchHighlight;
        controller.textController.activeMatchBackgroundColor =
            palette.activeMatchHighlight;

        return LayoutBuilder(
          builder: (context, constraints) {
            final showGutter = settings.showLineNumbers &&
                (!settings.wordWrap ||
                    controller.textController.text.length <=
                        _wrappedGutterMaxChars);

            final gutterWidth = showGutter
                ? _gutterWidthForLineCount(lineCount, settings.fontSize)
                : 0.0;
            final availableTextWidth =
                math.max(120.0, constraints.maxWidth - gutterWidth);

            _ensureLayoutMetrics(
              context: context,
              settings: settings,
              textAreaWidth: availableTextWidth,
            );

            final textStyle = _buildTextStyle(context, settings);
            final strutStyle = _buildStrutStyle(settings);

            final textField = TextField(
              controller: controller.textController,
              focusNode: widget.focusNode,
              readOnly: isReadMode,
              showCursor: !isReadMode,
              enableInteractiveSelection: true,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              scrollPhysics: const NeverScrollableScrollPhysics(),
              style: textStyle,
              strutStyle: strutStyle,
              cursorColor: Theme.of(context).colorScheme.primary,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: isReadMode ? '当前文档为空' : '开始输入内容，或从左上角菜单打开 TXT 文件...',
                hintStyle: textStyle.copyWith(color: palette.hintText),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: _horizontalPadding,
                  vertical: _topBottomPadding,
                ),
              ),
            );

            final editorArea = settings.wordWrap
                ? textField
                : Scrollbar(
                    controller: _horizontalController,
                    thumbVisibility: false,
                    child: SingleChildScrollView(
                      controller: _horizontalController,
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: math.max(
                          availableTextWidth,
                          _unwrappedMaxLineWidth + _horizontalPadding * 2 + 48,
                        ),
                        child: textField,
                      ),
                    ),
                  );

            return Container(
              color: palette.canvasBackground,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (!isReadMode && !widget.focusNode.hasFocus) {
                    widget.focusNode.requestFocus();
                  }
                },
                child: Scrollbar(
                  controller: _verticalController,
                  child: SingleChildScrollView(
                    controller: _verticalController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showGutter)
                            _LineNumberGutter(
                              width: gutterWidth,
                              minHeight: math.max(
                                constraints.maxHeight,
                                _totalContentHeight,
                              ),
                              lineTops: _lineTops,
                              topPadding: _topBottomPadding,
                              lineHeightPx: _measuredLineHeightPx,
                              activeLine: controller.cursorPosition.line,
                              fontSize: math.max(11.0, settings.fontSize * 0.78),
                              backgroundColor: palette.gutterBackground,
                              borderColor: palette.chromeBorder,
                              textColor: palette.gutterText,
                              activeTextColor:
                                  Theme.of(context).colorScheme.primary,
                            ),
                          Expanded(child: editorArea),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _LineNumberGutter extends StatelessWidget {
  const _LineNumberGutter({
    required this.width,
    required this.minHeight,
    required this.lineTops,
    required this.topPadding,
    required this.lineHeightPx,
    required this.activeLine,
    required this.fontSize,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.activeTextColor,
  });

  final double width;
  final double minHeight;
  final List<double> lineTops;
  final double topPadding;
  final double lineHeightPx;
  final int activeLine;
  final double fontSize;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final Color activeTextColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, minHeight),
      painter: _LineNumberPainter(
        lineTops: lineTops,
        topPadding: topPadding,
        lineHeightPx: lineHeightPx,
        activeLine: activeLine,
        fontSize: fontSize,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        textColor: textColor,
        activeTextColor: activeTextColor,
      ),
    );
  }
}

class _LineNumberPainter extends CustomPainter {
  _LineNumberPainter({
    required this.lineTops,
    required this.topPadding,
    required this.lineHeightPx,
    required this.activeLine,
    required this.fontSize,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
    required this.activeTextColor,
  });

  final List<double> lineTops;
  final double topPadding;
  final double lineHeightPx;
  final int activeLine;
  final double fontSize;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final Color activeTextColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(size.width - 0.5, 0),
      Offset(size.width - 0.5, size.height),
      borderPaint,
    );

    if (lineTops.isEmpty) return;

    final clipBounds = canvas.getLocalClipBounds();
    final minY = clipBounds.top - lineHeightPx * 2;
    final maxY = clipBounds.bottom + lineHeightPx * 2;

    var startIdx = _lowerBound(lineTops, minY - topPadding);
    if (startIdx > 0) startIdx--;

    final normalStyle = TextStyle(
      fontSize: fontSize,
      fontFamily: 'monospace',
      color: textColor,
    );
    final activeStyle = TextStyle(
      fontSize: fontSize,
      fontFamily: 'monospace',
      fontWeight: FontWeight.w600,
      color: activeTextColor,
    );

    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.right,
    );

    for (var i = startIdx; i < lineTops.length; i++) {
      final y = topPadding + lineTops[i];
      if (y > maxY) break;

      final lineNumber = i + 1;
      final isActive = lineNumber == activeLine;
      painter.text = TextSpan(
        text: '$lineNumber',
        style: isActive ? activeStyle : normalStyle,
      );
      painter.layout(minWidth: size.width - 8, maxWidth: size.width - 8);
      final verticalCenterOffset =
          math.max(0.0, (lineHeightPx - painter.height) / 2.0);
      painter.paint(canvas, Offset(2, y + verticalCenterOffset));
    }
    painter.dispose();
  }

  int _lowerBound(List<double> sorted, double target) {
    var lo = 0;
    var hi = sorted.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (sorted[mid] < target) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  @override
  bool shouldRepaint(covariant _LineNumberPainter oldDelegate) {
    return oldDelegate.lineTops != lineTops ||
        oldDelegate.activeLine != activeLine ||
        oldDelegate.fontSize != fontSize ||
        oldDelegate.lineHeightPx != lineHeightPx ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.textColor != textColor ||
        oldDelegate.activeTextColor != activeTextColor;
  }
}

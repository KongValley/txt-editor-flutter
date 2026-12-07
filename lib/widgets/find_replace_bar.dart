import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../theme/editor_theme.dart';
import 'design_system.dart';

class FindReplaceBar extends StatefulWidget {
  const FindReplaceBar({
    super.key,
    required this.controller,
  });

  final EditorController controller;

  @override
  State<FindReplaceBar> createState() => _FindReplaceBarState();
}

class _FindReplaceBarState extends State<FindReplaceBar> {
  final TextEditingController _findInput = TextEditingController();
  final TextEditingController _replaceInput = TextEditingController();
  final FocusNode _findFocus = FocusNode();
  final FocusNode _replaceFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _findInput.text = widget.controller.searchQuery;
    _replaceInput.text = widget.controller.replaceQuery;
    widget.controller.addListener(_syncFromController);
  }

  @override
  void didUpdateWidget(covariant FindReplaceBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncFromController);
      widget.controller.addListener(_syncFromController);
      _syncFromController();
    }
  }

  void _syncFromController() {
    if (!mounted) return;
    final query = widget.controller.searchQuery;
    if (_findInput.text != query && !_findFocus.hasFocus) {
      _findInput.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    final replace = widget.controller.replaceQuery;
    if (_replaceInput.text != replace && !_replaceFocus.hasFocus) {
      _replaceInput.value = TextEditingValue(
        text: replace,
        selection: TextSelection.collapsed(offset: replace.length),
      );
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFromController);
    _findInput.dispose();
    _replaceInput.dispose();
    _findFocus.dispose();
    _replaceFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        if (!widget.controller.isFindPanelVisible) {
          return const SizedBox.shrink();
        }

        final palette = context.editorPalette;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final matches = widget.controller.searchMatches;
        final active = widget.controller.activeMatchIndex;
        final options = widget.controller.searchOptions;
        final isReadMode = widget.controller.isReadMode;
        final showReplace = widget.controller.isReplaceExpanded;

        final countText = widget.controller.searchQuery.isEmpty
            ? ''
            : (matches.isEmpty ? '0/0' : '${active + 1}/${matches.length}');

        return Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: palette.canvasBackground,
            border: Border(
              bottom: BorderSide(color: palette.chromeBorder),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: palette.elevatedSurface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: palette.chromeBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (!isReadMode) ...[
                      AppIconAction(
                        icon: showReplace
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        tooltip: showReplace ? '隐藏替换' : '展开替换',
                        size: 28,
                        iconSize: 18,
                        onTap: () =>
                            widget.controller.setReplaceExpanded(!showReplace),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: AppInputField(
                        controller: _findInput,
                        focusNode: _findFocus,
                        autofocus: true,
                        compact: true,
                        prefixIcon: Icons.search_rounded,
                        hintText: '查找内容...',
                        textInputAction: TextInputAction.search,
                        suffix: countText.isEmpty
                            ? null
                            : Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Container(
                                  key: const ValueKey('find_match_count_badge'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: matches.isEmpty
                                        ? palette.danger.withValues(alpha: 0.14)
                                        : palette.activeSurface,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    countText,
                                    style: TextStyle(
                                      fontSize: 11,
                                      height: 1.2,
                                      leadingDistribution:
                                          TextLeadingDistribution.even,
                                      fontWeight: FontWeight.w600,
                                      color: matches.isEmpty
                                          ? palette.danger
                                          : palette.accent,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                        onChanged: widget.controller.updateSearchQuery,
                        onSubmitted: (_) => widget.controller.nextMatch(),
                      ),
                    ),
                    const SizedBox(width: 4),
                    AppIconAction(
                      icon: Icons.keyboard_arrow_up_rounded,
                      tooltip: '上一个',
                      size: 28,
                      iconSize: 18,
                      enabled: matches.isNotEmpty,
                      onTap: widget.controller.previousMatch,
                    ),
                    AppIconAction(
                      icon: Icons.keyboard_arrow_down_rounded,
                      tooltip: '下一个',
                      size: 28,
                      iconSize: 18,
                      enabled: matches.isNotEmpty,
                      onTap: widget.controller.nextMatch,
                    ),
                    AppIconAction(
                      icon: Icons.close_rounded,
                      tooltip: '关闭查找',
                      size: 28,
                      iconSize: 17,
                      onTap: () => widget.controller.setFindPanelVisible(false),
                    ),
                  ],
                ),
                if (widget.controller.searchError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 6),
                    child: Text(
                      widget.controller.searchError!,
                      style: TextStyle(fontSize: 12, color: palette.danger),
                    ),
                  ),
                if (showReplace && !isReadMode) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const SizedBox(width: 32),
                      Expanded(
                        child: AppInputField(
                          controller: _replaceInput,
                          focusNode: _replaceFocus,
                          compact: true,
                          prefixIcon: Icons.find_replace_rounded,
                          hintText: '替换为...',
                          onChanged: widget.controller.updateReplaceQuery,
                        ),
                      ),
                      const SizedBox(width: 6),
                      AppHoverButton(
                        label: '替换',
                        compact: true,
                        enabled: matches.isNotEmpty,
                        onTap: widget.controller.replaceCurrentMatch,
                      ),
                      const SizedBox(width: 4),
                      AppHoverButton(
                        label: '全部',
                        compact: true,
                        isAccent: true,
                        enabled: matches.isNotEmpty,
                        onTap: widget.controller.replaceAllMatches,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _SearchOptionPill(
                      label: '区分大小写 Aa',
                      selected: options.caseSensitive,
                      onTap: () => widget.controller.updateSearchOptions(
                        options.copyWith(caseSensitive: !options.caseSensitive),
                      ),
                    ),
                    _SearchOptionPill(
                      label: '全词匹配',
                      selected: options.wholeWord,
                      onTap: () => widget.controller.updateSearchOptions(
                        options.copyWith(wholeWord: !options.wholeWord),
                      ),
                    ),
                    _SearchOptionPill(
                      label: '正则 .*',
                      selected: options.useRegex,
                      onTap: () => widget.controller.updateSearchOptions(
                        options.copyWith(useRegex: !options.useRegex),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SearchOptionPill extends StatelessWidget {
  const _SearchOptionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppInteractiveSurface(
      onTap: onTap,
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
            palette.accent.withValues(alpha: 0.45),
            palette.accent.withValues(alpha: 0.68),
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
          fg = pressed
              ? palette.textPrimary
              : Color.lerp(palette.textSecondary, palette.textPrimary, t)!;
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: fg,
            ),
          ),
        );
      },
    );
  }
}
